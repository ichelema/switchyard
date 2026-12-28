# Organizers

An organizer chooses which [actions](01-actions.md) run and in what order.
`with` takes a hash or an existing context. `reduce` accepts a list of steps
or an array and returns the context. Use a fresh hash for each top-level call,
and don't share a live context across threads.

## Import an order line

Suppose a CSV reader gives you a product code and a quantity as strings.
Look up the price in cents and append a line to the order only if both inputs
are valid. The catalog and the order are ordinary Ruby collections, so you can
run this example without a database. Save it as `import_line.rb` to follow the
[testing example](07-testing.md#test-an-import-without-writing-to-the-order).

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
Those are [two separate decisions](06-functional-programming.md#complex-example-in-a-builder-action).
A price of zero is valid: only a missing price becomes `None`.

### See what runs

The log is the easiest way to see what happens inside an organizer: which
actions run, which keys each one adds and where the workflow stops. It is off by
default. Turn it on and import two lines, the second with a wrong quantity. The
formatter leaves out the time and the process number:

```ruby
require_relative "import_line"

logger = Logger.new($stdout)
logger.formatter = ->(level, _time, _program, message) { "#{level} #{message}\n" }
Switchyard::Configuration.logger = logger

catalog = { "TEA" => 350 }
ImportLine.call(row: { sku: "tea", quantity: "2" }, catalog:, lines: [])
puts
ImportLine.call(row: { sku: "tea", quantity: "two" }, catalog:, lines: [])
```

```text
INFO [Switchyard] - calling organizer <ImportLine>
INFO [Switchyard] -     keys in context: :row, :catalog, :lines
INFO [Switchyard] - executing <ReadProductCode>
INFO [Switchyard] -   expects: :row
INFO [Switchyard] -   promises: :sku
INFO [Switchyard] -     keys in context: :row, :catalog, :lines, :sku
INFO [Switchyard] - executing <ReadQuantity>
INFO [Switchyard] -   expects: :row
INFO [Switchyard] -   promises: :quantity
INFO [Switchyard] -     keys in context: :row, :catalog, :lines, :sku, :quantity
INFO [Switchyard] - executing <LookUpPrice>
INFO [Switchyard] -   expects: :sku, :catalog
INFO [Switchyard] -   promises: :unit_cents
INFO [Switchyard] -     keys in context: :row, :catalog, :lines, :sku, :quantity, :unit_cents
INFO [Switchyard] - executing <AppendLine>
INFO [Switchyard] -   expects: :sku, :quantity, :unit_cents, :lines
INFO [Switchyard] -   promises: :line_total
INFO [Switchyard] -     keys in context: :row, :catalog, :lines, :sku, :quantity, :unit_cents, :line_total

INFO [Switchyard] - calling organizer <ImportLine>
INFO [Switchyard] -     keys in context: :row, :catalog, :lines
INFO [Switchyard] - executing <ReadProductCode>
INFO [Switchyard] -   expects: :row
INFO [Switchyard] -   promises: :sku
INFO [Switchyard] -     keys in context: :row, :catalog, :lines, :sku
WARN [Switchyard] - :-((( <ReadQuantity> has failed...
WARN [Switchyard] - context message: Expected a whole number
```

In the first import the keys grow with each action, up to `:line_total`. The
second one ends at the action that failed, with its message.

Only an organizer writes the log: an action that you run on its own doesn't. A
[construct](03-organizer-constructs.md) such as `iterate` appears as
`<#<Proc:...>>`, and the steps inside it start with another `calling organizer`
line. To choose where the log goes, see [Logging](08-configuration.md#logging).

## Branches and loops

An ETL workflow extracts data, transforms it and loads it somewhere else. This
one pulls the sales from an API, warns the team if there are none, converts
each sale, loads the rows and notifies the team. Each step is an action:

```ruby
require "switchyard"

class PullSales
  extend Switchyard::Action
  expects :api
  promises :sales

  executed do |ctx|
    response = try! { ctx.api.call }
    ctx.fail_and_return!("The API is not available") if response.failure?
    ctx.sales = response.value
  end
end

class WarnTeam
  extend Switchyard::Action
  expects :messages

  executed { |ctx| ctx.messages << "The API returned no sales" }
end

class ConvertSale
  extend Switchyard::Action
  expects :sale, :rows

  executed do |ctx|
    ctx.rows << { sku: ctx.sale[:sku].upcase, cents: (ctx.sale[:price] * 100).round }
  end
end

class LoadRows
  extend Switchyard::Action
  expects :rows, :warehouse

  executed { |ctx| ctx.warehouse.concat(ctx.rows) }
end

class NotifyTeam
  extend Switchyard::Action
  expects :rows, :messages

  executed { |ctx| ctx.messages << "Loaded #{ctx.rows.length} rows" }
end
```

Without an organizer, you write the code that connects them. It mixes the steps
with an early return, a condition, a loop and the current element:

```ruby
def import_by_hand(api:, warehouse:, messages:)
  ctx = PullSales.execute(api:, warehouse:, messages:, rows: [])
  return ctx if ctx.failure?

  WarnTeam.execute(ctx) if ctx.sales.empty?
  ctx.sales.each do |sale|
    ctx[:sale] = sale
    ConvertSale.execute(ctx)
  end
  LoadRows.execute(ctx)
  NotifyTeam.execute(ctx)
end

api = -> { [{ sku: "tea", price: 3.5 }, { sku: "mug", price: 12 }] }
puts import_by_hand(api:, warehouse: [], messages: [])[:messages] # Loaded 2 rows
```

An organizer lists the same steps. `reduce_if` replaces the condition.
`iterate` replaces the loop: it takes the collection key `:sales` and places
the current element under its singular name, `:sale`. The early return is gone,
because a failure already stops the steps that follow:

```ruby
class ImportSales
  extend Switchyard::Organizer

  def self.call(api:, warehouse:, messages:)
    with(api:, warehouse:, messages:, rows: []).reduce(
      PullSales,
      reduce_if(->(ctx) { ctx.sales.empty? }, [WarnTeam]),
      iterate(:sales, [ConvertSale]),
      LoadRows,
      NotifyTeam
    )
  end
end

apis = [
  -> { [{ sku: "tea", price: 3.5 }, { sku: "mug", price: 12 }] },
  -> { [] },
  -> { raise IOError, "connection refused" }
]
warehouse = []

apis.each do |api|
  messages = []
  result = ImportSales.call(api:, warehouse:, messages:)
  puts result.success? ? messages.join(", ") : result.message
end
puts warehouse.sum { |row| row[:cents] }
```

```text
Loaded 2 rows
The API returned no sales, Loaded 0 rows
The API is not available
1550
```

The steps of an organizer also get [hooks](04-action-hooks.md) and
[logging](#see-what-runs) without changes to the actions. All the
iterations share one context, so `ConvertSale` adds to the same `rows`.

`reduce_if` and `iterate` are two of the ten
[organizer constructs](03-organizer-constructs.md). The next guide shows what
each of them does.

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
