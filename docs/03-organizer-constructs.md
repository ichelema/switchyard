# Organizer constructs

An organizer runs its steps from the first to the last. A construct is a step
that changes this order, or prepares the context for the steps that follow. You
can put a construct anywhere in the list, and inside another construct.

| Construct | In plain Ruby | What it does |
| --- | --- | --- |
| [reduce_if](#reduce_if) | `if` | Runs the steps if the condition is true. |
| [reduce_if_else](#reduce_if_else) | `if`/`else` | Chooses between two lists of steps. |
| [reduce_case](#reduce_case) | `case`/`when` | Chooses the steps by the value of a key. |
| [reduce_until](#reduce_until) | `begin`/`end until` | Repeats the steps until the condition is true. |
| [reduce_while](#reduce_while) | `break unless` before each step | Goes through the steps once, and stops when the condition is false. |
| [iterate](#iterate) | `each` | Runs the steps for each element of a collection. |
| [with_callback](#with_callback) | `yield` | Lets an action decide when the steps run. |
| [execute](#execute) | a line of code | Runs a block, without a class. |
| [add_to_context](#add_to_context) | an assignment | Adds values to the context. |
| [add_aliases](#add_aliases) | `alias` | Gives a key a second name. |

All ten are covered by acceptance tests in `spec/acceptance/organizer/*_spec.rb`.

The examples prepare an order. They share these actions, which write in `log`
what they do, so the output shows the steps that ran. Save them as `steps.rb`:

```ruby
require "switchyard"

class Pack
  extend Switchyard::Action
  expects :log

  executed { |ctx| ctx.log << "pack" }
end

class PackItem
  extend Switchyard::Action
  expects :item, :log

  executed { |ctx| ctx.log << "pack #{ctx.item}" }
end

class WrapGift
  extend Switchyard::Action
  expects :log

  executed { |ctx| ctx.log << "wrap" }
end

class Ship
  extend Switchyard::Action
  expects :log

  executed { |ctx| ctx.log << "ship" }
end

class Reorder
  extend Switchyard::Action
  expects :log

  executed { |ctx| ctx.log << "reorder" }
end
```

## reduce_if

Runs the steps only if the condition is true. The condition receives the
context. The steps after the construct run in both cases.

```ruby
require_relative "steps"

class SendOrder
  extend Switchyard::Organizer

  def self.call(gift:)
    with(gift:, log: []).reduce(
      Pack,
      reduce_if(->(ctx) { ctx[:gift] }, [WrapGift]),
      Ship
    )
  end
end

puts SendOrder.call(gift: true)[:log].join(", ")  # pack, wrap, ship
puts SendOrder.call(gift: false)[:log].join(", ") # pack, ship
```

## reduce_if_else

Runs the first list if the condition is true, the second list otherwise.

```ruby
require_relative "steps"

class SendOrReorder
  extend Switchyard::Organizer

  def self.call(stock:)
    with(stock:, log: []).reduce(
      reduce_if_else(->(ctx) { ctx[:stock].positive? }, [Pack, Ship], [Reorder])
    )
  end
end

puts SendOrReorder.call(stock: 3)[:log].join(", ") # pack, ship
puts SendOrReorder.call(stock: 0)[:log].join(", ") # reorder
```

## reduce_case

Chooses the steps by the value of a single key. `value:` names the key, not its
current value. `else:` is required. The string `"pickup"` doesn't match the
symbol `:pickup`, so normalize external values first.

```ruby
require_relative "steps"

class Deliver
  extend Switchyard::Organizer

  def self.call(delivery:)
    with(delivery:, log: []).reduce(
      reduce_case(
        value: :delivery,
        when: {
          courier: [Pack, Ship],
          pickup: [Pack]
        },
        else: [execute { |ctx| ctx.fail!("Unknown delivery") }]
      )
    )
  end
end

puts Deliver.call(delivery: :courier)[:log].join(", ") # pack, ship
puts Deliver.call(delivery: :pickup)[:log].join(", ")  # pack
puts Deliver.call(delivery: :drone).message            # Unknown delivery
```

## reduce_until

Repeats the whole list until the condition is true. The condition is checked
after each round, so the steps run at least once. Make sure that it becomes true
at some point: here the payment succeeds, or there are no cards left.

```ruby
require_relative "steps"

class TryCard
  extend Switchyard::Action
  expects :cards, :log
  promises :paid

  executed do |ctx|
    card = ctx.cards.shift
    ctx.paid = card == "valid"
    ctx.log << "#{card} card"
  end
end

class Pay
  extend Switchyard::Organizer

  def self.call(cards:)
    with(cards:, log: []).reduce(
      reduce_until(->(ctx) { ctx[:paid] || ctx[:cards].empty? }, [TryCard])
    )
  end
end

puts Pay.call(cards: %w[expired valid blocked])[:log].join(", ") # expired card, valid card
puts Pay.call(cards: %w[expired])[:paid]                         # false
```

## reduce_while

Checks the condition before each step, and leaves the list when it is false.
Unlike a `while` loop, it doesn't start again from the first step. Use it when
the steps are alternatives, and one of them is enough:

```ruby
require_relative "steps"

class ContactCustomer
  extend Switchyard::Organizer

  def self.call(answers:)
    with(answers:, reached: false, log: []).reduce(
      reduce_while(->(ctx) { !ctx[:reached] }, [try("email"), try("sms"), try("phone")])
    )
  end

  def self.try(channel)
    execute do |ctx|
      ctx[:log] << channel
      ctx[:reached] = ctx[:answers] == channel
    end
  end
end

puts ContactCustomer.call(answers: "sms")[:log].join(", ")  # email, sms
puts ContactCustomer.call(answers: "none")[:log].join(", ") # email, sms, phone
```

## iterate

Runs the steps for each element of a collection that is already in the context.
The current element is under the singular name of the key: `:items` gives
`:item`. All the rounds share one context.

```ruby
require_relative "steps"

class PackItems
  extend Switchyard::Organizer

  def self.call(items:)
    with(items:, log: []).reduce(iterate(:items, [PackItem]), Ship)
  end
end

puts PackItems.call(items: %w[tea mug])[:log].join(", ") # pack tea, pack mug, ship
puts PackItems.call(items: [])[:log].join(", ")          # ship
```

## with_callback

Like `iterate`, but an action decides when the steps run. The action finds them
in `ctx.callback`, and calls it as many times as it needs. Use it for data that
you read a little at a time: here the action reads one line, and packs it, before
it reads the next one.

```ruby
require "stringio"
require_relative "steps"

class ReadItems
  extend Switchyard::Action
  expects :file, :callback

  executed do |ctx|
    ctx.file.each_line(chomp: true) do |line|
      ctx[:item] = line
      ctx.callback.call(ctx)
    end
  end
end

class PackFromFile
  extend Switchyard::Organizer

  def self.call(file:)
    with(file:, log: []).reduce(with_callback(ReadItems, [PackItem]), Ship)
  end
end

puts PackFromFile.call(file: StringIO.new("tea\nmug\n"))[:log].join(", ") # pack tea, pack mug, ship
```

## execute

Runs a block or a lambda as a step. Use it for short operations that don't need
their own contract. If an operation needs its own tests or rollback, give it an
action instead.

```ruby
require_relative "steps"

class AddShipping
  extend Switchyard::Organizer

  def self.call(cents:)
    with(cents:).reduce(
      execute { |ctx| ctx[:shipping] = ctx[:cents] >= 5000 ? 0 : 490 },
      execute { |ctx| ctx[:total] = ctx[:cents] + ctx[:shipping] }
    )
  end
end

puts AddShipping.call(cents: 1200)[:total] # 1690
puts AddShipping.call(cents: 6000)[:total] # 6000
```

## add_to_context

Adds values for the steps that follow. Each key also gets its reader and writer,
such as `ctx.currency`. Use it for a value that one part of the workflow needs
and the caller doesn't have to know.

```ruby
require_relative "steps"

class PrintPrice
  extend Switchyard::Action
  expects :cents, :currency
  promises :label

  executed { |ctx| ctx.label = format("%.2f %s", ctx.cents / 100.0, ctx.currency) }
end

class LabelPrice
  extend Switchyard::Organizer

  def self.call(cents:)
    with(cents:).reduce(add_to_context(currency: "EUR"), PrintPrice)
  end
end

result = LabelPrice.call(cents: 1690)
puts result.label    # 16.90 EUR
puts result.currency # EUR
```

## add_aliases

Gives a key a second name from that point on. Both names read and write the same
value. Use it to connect two actions that call the same thing in different ways.
For an alias that is valid in the whole organizer, see
[Key aliases](02-organizers.md#key-aliases).

```ruby
require_relative "steps"

class FindCustomer
  extend Switchyard::Action
  promises :customer

  executed { |ctx| ctx.customer = "Ada" }
end

class WriteAddress
  extend Switchyard::Action
  expects :recipient
  promises :address

  executed { |ctx| ctx.address = "To: #{ctx.recipient}" }
end

class AddressParcel
  extend Switchyard::Organizer

  def self.call
    with({}).reduce(FindCustomer, add_aliases(customer: :recipient), WriteAddress)
  end
end

puts AddressParcel.call.address # To: Ada
```

## Stop inside a construct

A failure inside a construct stops the whole workflow, as it does outside.
`skip_remaining!` skips only the steps left in the construct: inside `iterate`,
the loop goes on with the next element. To leave the whole workflow with a
success, use `skip_all_remaining!`. See
[Skipping Everything](05-error-handling.md#skipping-everything-including-nested-scopes).
