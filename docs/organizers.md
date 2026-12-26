# Organizers

An organizer chooses which [actions](actions.md) run and in what order.
`with` takes a hash or an existing context. `reduce` accepts a list of steps
or an array and returns the context. Use a fresh hash for each top-level call.

## Import an order line

Suppose a CSV reader gives you a product code and a quantity as strings.
Look up the price in cents and append a line to the order only if both inputs
are valid. The catalog and the order are ordinary Ruby collections, so you can
run this example without a database. Save it as `import_line.rb` to follow the
[testing example](testing.md#test-an-import-without-writing-to-the-order).

```ruby
require "switchyard"

class ReadProductCode
  extend Switchyard::Action
  expects :row
  promises :sku

  executed do |ctx|
    code = ctx.row[:sku].to_s.strip.upcase
    ctx.fail_and_return!("Missing product code") if code.empty?
    ctx.sku = code
  end
end

class ReadQuantity
  extend Switchyard::Action
  expects :row
  promises :quantity

  executed do |ctx|
    parsed = try! { Integer(ctx.row[:quantity], 10) }
      .map_err { Failure("Expected a whole number") }
    checked = parsed >> method(:positive)
    ctx.fail_and_return!(checked.value) if checked.failure?
    ctx.quantity = checked.value
  end

  def self.positive(number)
    number.positive? ? Success(number) : Failure("Quantity must be positive")
  end
end

class LookUpPrice
  extend Switchyard::Action
  expects :sku, :catalog
  promises :unit_cents

  executed do |ctx|
    price = ctx.Option.some?(ctx.catalog[ctx.sku])
    ctx.fail_and_return!("Unknown product: #{ctx.sku}") if price.none?
    ctx.unit_cents = price.value
  end
end

class AppendLine
  extend Switchyard::Action
  expects :sku, :quantity, :unit_cents, :lines
  promises :line_total

  executed do |ctx|
    ctx.line_total = ctx.quantity * ctx.unit_cents
    ctx.lines << { sku: ctx.sku, quantity: ctx.quantity, cents: ctx.line_total }
  end
end

class ImportLine
  extend Switchyard::Organizer

  def self.call(row:, catalog:, lines:)
    with(row:, catalog:, lines:).reduce(ReadProductCode, ReadQuantity, LookUpPrice, AppendLine)
  end
end
```

Run this from the same directory, for example as `demo.rb`:

```ruby
require_relative "import_line"

catalog = { "TEA" => 350 }
lines = []
rows = [
  { sku: " tea ", quantity: "2" },
  { sku: "TEA", quantity: "two" },
  { sku: "TEA", quantity: "0" },
  { sku: "COFFEE", quantity: "1" }
]

rows.each do |row|
  result = ImportLine.call(row:, catalog:, lines:)
  puts result.success? ? result.line_total : result.message
end
puts lines.length
```

```text
700
Expected a whole number
Quantity must be positive
Unknown product: COFFEE
1
```

Each call gets its own context, but all four calls receive the same `lines`
array. Only `AppendLine` changes it. Inside `ReadQuantity`, a failed parse
skips `positive`. The call to `fail_and_return!` then stops the organizer.
Those are [two separate decisions](functional-programming.md#from-a-result-to-a-context).
A price of zero is valid: only a missing price becomes `None`.

## Branches and loops

For a simple total, plain Ruby is often enough:

```ruby
invoices = [{ balance: 15, paid: false }, { balance: 9, paid: true }]
total = 0
invoices.each do |invoice|
  next if invoice[:paid]
  total += invoice.fetch(:balance)
end
puts total           # 15
puts total.positive? # true
```

When each item needs several steps, `iterate` lets you add actions without
putting the loop inside them. `reduce_if` replaces the condition in the loop.
Here the organizer visits each invoice, adds unpaid balances to a total and
sets a flag if the customer needs a reminder. Each iteration shares the same
context. `iterate` takes the collection key `:invoices` and places the current
entry under its singular name, `:invoice`.

```ruby
require "switchyard"

class AddBalance
  extend Switchyard::Action
  expects :invoice, :total
  promises :total

  executed do |ctx|
    ctx.total += ctx.invoice.fetch(:balance)
  end
end

class ReviewInvoices
  extend Switchyard::Organizer

  def self.call(invoices:)
    with(invoices:, total: 0).reduce(
      iterate(:invoices, [
        reduce_if(->(ctx) { !ctx[:invoice][:paid] }, [AddBalance])
      ]),
      execute { |ctx| ctx[:send_reminder] = ctx[:total].positive? }
    )
  end
end

invoices = [{ balance: 15, paid: false }, { balance: 9, paid: true }]
result = ReviewInvoices.call(invoices: invoices)
puts result[:total]         # 15
puts result[:send_reminder] # true
```

Use `execute` for short operations that don't need their own contract. If an
operation needs its own tests or rollback, give it an action instead.

The links below open runnable examples in the acceptance specs.

| Step | Behavior |
| --- | --- |
| [reduce_if](../spec/acceptance/organizer/reduce_if_spec.rb) | Run the steps if the predicate is true. |
| [reduce_if_else](../spec/acceptance/organizer/reduce_if_else_spec.rb) | Choose between two lists of steps. |
| [reduce_case](../spec/acceptance/organizer/reduce_case_spec.rb) | Select steps by a context key using `value:`, `when:` and `else:`. |
| [reduce_until](../spec/acceptance/organizer/reduce_until_spec.rb) | Run the list at least once, then repeat until the predicate is true. |
| [reduce_while](../spec/acceptance/organizer/reduce_while_spec.rb) | Check the predicate before each step in a single pass. This does not repeat the list. |
| [iterate](../spec/acceptance/organizer/iterate_spec.rb) | Run the steps for each element of a collection already in the context. |
| [execute](../spec/acceptance/organizer/execute_spec.rb) | Pass the context to a block or lambda. |
| [with_callback](../spec/acceptance/organizer/with_callback_spec.rb) | Provide a callback so an action can run steps as items arrive. |
| [add_to_context](../spec/acceptance/organizer/add_to_context_spec.rb) | Add values and their accessors before the next step. |
| [add_aliases](../spec/acceptance/organizer/add_aliases_spec.rb) | Add key aliases partway through a workflow. |

To skip just one item or stop the whole workflow, see [scoped skips](error-handling.md#stop-successfully).

### Choose a branch by value

Use `reduce_case` when the next action depends on a single context entry.
`value:` names the key, not its current value. Each branch is a list of steps.
The fallback is required. A string such as `"paid"` won't match the symbol
`:paid`, so normalize external values first.

```ruby
require "switchyard"

class RouteInvoice
  extend Switchyard::Organizer

  def self.call(status:)
    with(status:).reduce(
      reduce_case(
        value: :status,
        when: {
          paid: [add_to_context(task: :send_receipt)],
          overdue: [add_to_context(task: :send_reminder)]
        },
        else: [execute { |ctx| ctx.fail!("Unknown status") }]
      )
    )
  end
end

puts RouteInvoice.call(status: :paid).task       # send_receipt
puts RouteInvoice.call(status: :overdue).task    # send_reminder
puts RouteInvoice.call(status: :draft).message   # Unknown status
```

## Key aliases

If one action produces `:customer` and another expects `:recipient`, give the
original key an alias. Both names read and write the same value. `to_h` keeps
only the original key.

```ruby
require "switchyard"

class AddressLetter
  extend Switchyard::Action
  expects :recipient
  promises :opening

  executed do |ctx|
    ctx.opening = "Dear #{ctx.recipient},"
  end
end

class WriteLetter
  extend Switchyard::Organizer
  aliases customer: :recipient

  def self.call(customer:)
    with(customer:).reduce(AddressLetter)
  end
end

puts WriteLetter.call(customer: "Ada").opening # Dear Ada,
```

## Hooks and timing

Suppose you want to trace a letter as it passes through an organizer. You
could put the tracing in the action itself:

```ruby
require "switchyard"

class TracedAddressLetter
  extend Switchyard::Action
  expects :recipient, :trace
  promises :opening

  executed do |ctx|
    ctx.trace << ctx.current_action.name
    ctx.opening = "Dear #{ctx.recipient},"
    ctx.trace << :done
  end
end

p TracedAddressLetter.execute(recipient: "Ada", trace: []).trace # ["TracedAddressLetter", :done]
```

Now every caller must supply a trace, even if it only wants the greeting.
Move the tracing to `before_actions` and `after_actions` instead. Each hook
receives the context. Use `around_each` to measure elapsed time: call the
supplied block once and return its result.

This version reuses the original `AddressLetter` from [Key aliases](#key-aliases).
It doesn't need `TracedAddressLetter`.

```ruby
class MeasureStep
  def self.call(ctx)
    start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    result = yield
    ctx[:seconds] = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
    result
  end
end

class TraceLetter
  extend Switchyard::Organizer
  before_actions ->(ctx) { ctx[:trace] << ctx.current_action.name }
  after_actions ->(ctx) { ctx[:trace] << :done }

  def self.call(recipient:)
    with(recipient:, trace: []).around_each(MeasureStep).reduce(AddressLetter)
  end
end

result = TraceLetter.call(recipient: "Ada")
p result[:trace]              # ["AddressLetter", :done]
puts result[:seconds] >= 0    # true
```

`MeasureStep` stores one duration. With several steps, append each duration
to an array instead of overwriting the previous one.

### Attach a hook from outside

Continue with `TraceLetter` above. Assigning `before_actions=` replaces the
existing before hooks; it doesn't change the after hooks. A guard on
`current_action` limits the new behavior to a particular action.

```ruby
TraceLetter.before_actions = lambda do |ctx|
  next unless ctx.current_action == AddressLetter

  ctx[:trace] << :addressing
end

p TraceLetter.call(recipient: "Ada")[:trace] # [:addressing, :done]
```

`after_actions=` works the same way. Configure hooks, aliases and
[logging](configuration.md) before serving concurrent calls. They belong to
the organizer class, not one request. A fresh context per call lets workers
share the organizer without sharing a live context.
