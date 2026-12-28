# Action hooks

An organizer can run your own code around its actions, without changing them:

- `around_each` wraps each action, for example to measure how long it takes.
- `before_actions` and `after_actions` run right before and right after each action.

## Benchmarking Actions with Around Advice

When you need to profile a pipeline, adding timing code inside every single
action clutters your business logic.
Instead, use the organizer's `around_each` hook, which wraps each action call
as it is reduced in order.

```ruby
class LogDuration
  def self.call(context)
    start_time = Time.now
    result = yield
    duration = Time.now - start_time
    puts "#{context.current_action}: #{duration.round(1)} s"

    result
  end
end
```

`yield` runs the wrapped action. Pass the class to `around_each`, between `with` and `reduce`:

```ruby
require "switchyard"

class LooksUpTaxPercentageAction
  extend Switchyard::Action
  expects :order
  promises :tax_percentage

  executed { |context| context.tax_percentage = 20 }
end

class CalculatesOrderTaxAction
  extend Switchyard::Action
  expects :order, :tax_percentage

  executed do |context|
    context.order[:tax] = context.order[:total] * context.tax_percentage / 100
  end
end

class CalculatesTax
  extend Switchyard::Organizer

  def self.call(order)
    with(order: order).around_each(LogDuration).reduce(
      LooksUpTaxPercentageAction,
      CalculatesOrderTaxAction
    )
  end
end

result = CalculatesTax.call({ total: 50 })
puts "Tax: #{result.order[:tax]}"
```

```text
LooksUpTaxPercentageAction: 0.0 s
CalculatesOrderTaxAction: 0.0 s
Tax: 10
```

Any object you pass to `around_each` must implement:

```rb
def self.call(context)
  # …before logic…
  result = yield   # executes the action
  # …after logic…
  result
end
```

Read `context.current_action` after `yield`: before it, you still get the
previous action. `around_each` also wraps the steps skipped after a failure:
they show the name of the last action that ran.

This design lets you measure—or audit—every action without polluting
the actions themselves.

## Before and After Action Hooks

Sometimes you need to run code **right before** or **right after** each action.
Switchyard lets you do that with the `before_actions` and `after_actions` hooks.
Each hook accepts one (or many) lambdas that will be invoked by the organizer, keeping
instrumentation neatly separated from business logic.

The examples below share a user, a logger and two simple actions:

```ruby
require "switchyard"

User = Struct.new(:role) do
  def do_something
    puts "the user does something"
  end
end

LOGGER = Logger.new($stdout)
LOGGER.formatter = ->(_level, _time, _program, message) { "LOG: #{message}\n" }

class OneAction
  extend Switchyard::Action
  executed { |_ctx| puts "one" }
end

class ThreeAction
  extend Switchyard::Action
  executed { |_ctx| puts "three" }
end
```

### Example without hooks

```ruby
class SomeOrganizer
  extend Switchyard::Organizer

  def self.call(ctx)
    with(ctx).reduce(actions)
  end

  def self.actions
    [
      OneAction,
      TwoAction,
      ThreeAction
    ]
  end
end

class TwoAction
  extend Switchyard::Action
  expects :user, :logger

  executed do |ctx|
    # Logging information
    if ctx.user.role == "admin"
      ctx.logger.info("admin is doing something")
    end

    ctx.user.do_something
  end
end

SomeOrganizer.call(user: User.new("admin"), logger: LOGGER)
```

```text
one
LOG: admin is doing something
the user does something
three
```

Logging overwhelms the real work in `TwoAction`.
Let's move that concern into hooks.

### Option 1 — declare hooks inside the organizer

```ruby
class SomeOrganizer
  extend Switchyard::Organizer

  before_actions(lambda do |ctx|
    if ctx.current_action == TwoAction
      return unless ctx.user.role == "admin"

      ctx[:logger].info("admin is doing something")
    end
  end)

  after_actions(lambda do |ctx|
    if ctx.current_action == TwoAction
      return unless ctx.user.role == "admin"

      ctx[:logger].info("admin is DONE doing something")
    end
  end)

  def self.call(ctx)
    with(ctx).reduce(actions)
  end

  def self.actions
    [
      OneAction,
      TwoAction,
      ThreeAction
    ]
  end
end

class TwoAction
  extend Switchyard::Action
  expects :user

  executed do |ctx|
    ctx.user.do_something
  end
end

SomeOrganizer.call(user: User.new("admin"), logger: LOGGER)
```

```text
one
LOG: admin is doing something
the user does something
LOG: admin is DONE doing something
three
```

Now `TwoAction` is pure business logic.
Because `ctx.current_action` holds the class of the action being run, the hooks log
only for `TwoAction`, not `OneAction` or `ThreeAction`.

The hooks read the logger with `ctx[:logger]`: `ctx.logger` exists only if an
action declares that key.

An action that stops with `fail_and_return!` doesn't reach the `after_actions`
hooks.

### Option 2 — attach hooks from the outside

```ruby
SomeOrganizer.before_actions =
  lambda do |ctx|
    if ctx.current_action == TwoAction
      return unless ctx.user.role == "admin"

      ctx[:logger].info("admin is starting")
    end
  end

SomeOrganizer.call(user: User.new("admin"), logger: LOGGER)
```

```text
one
LOG: admin is starting
the user does something
LOG: admin is DONE doing something
three
```

The new hook replaces the `before_actions` hooks declared in the organizer.
`after_actions=` works the same way.

Set the hooks when your application starts, before any concurrent call: they
belong to the organizer class, so all its calls share them.

These ideas are originally from Aspect Oriented Programming, read more about them [here](https://en.wikipedia.org/wiki/Aspect-oriented_programming).
