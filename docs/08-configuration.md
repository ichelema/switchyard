# Configuration

Set application-wide options during startup. An organizer can override the
logger for its own workflow.

## Logging

The default logger writes nowhere. To see which actions run, as in the
[trace of an import](02-organizers.md#see-what-runs), send the log to standard
output:

```ruby
require "switchyard"

Switchyard::Configuration.logger = Logger.new($stdout)
```

For a separate destination, call `log_with` inside the organizer. This example
sends one organizer's logs to standard error, then silences the global logger.

```ruby
class ImportRows
  extend Switchyard::Organizer
  log_with Logger.new($stderr)
end

Switchyard::Configuration.logger = Logger.new(nil)
```

### Choose the level

Switchyard logs the organizer, successful actions, declared keys and skips
at `INFO`. A failed action and its message appear at `WARN`. This example
skips the remaining actions in the first run and fails in the second:

```ruby
require "switchyard"

class CheckImport
  extend Switchyard::Action
  expects :row_count

  executed do |ctx|
    ctx.fail_and_return!("Invalid count") if ctx.row_count.negative?
    ctx.skip_remaining!("No rows") if ctx.row_count.zero?
  end
end

class ImportBatch
  extend Switchyard::Organizer
  output = Logger.new($stdout)
  output.formatter = ->(level, _time, _prog, message) { "#{level} #{message}\n" }
  log_with output

  def self.call(row_count:)
    with(row_count:).reduce(CheckImport, execute { |ctx| ctx[:ready] = true })
  end
end

ImportBatch.call(row_count: 0)
ImportBatch.call(row_count: -1)
```

```text
INFO [Switchyard] - calling organizer <ImportBatch>
INFO [Switchyard] -     keys in context: :row_count
INFO [Switchyard] - ;-) <CheckImport> has decided to skip the rest of the actions
INFO [Switchyard] - context message: No rows
INFO [Switchyard] - calling organizer <ImportBatch>
INFO [Switchyard] -     keys in context: :row_count
WARN [Switchyard] - :-((( <CheckImport> has failed...
WARN [Switchyard] - context message: Invalid count
```

At `Logger::WARN` only the last two lines remain. The key list shows names,
not values, but the logger prints the outcome message. Keep sensitive data
out of failure and skip messages.

Use [action hooks](04-action-hooks.md) to time actions or
record application-specific events without changing the actions.

## Localizing Messages

Symbols passed to `fail!`/`succeed!` are looked up through a localization
adapter. Strings are used as they are. Two adapters ship with the gem:

- **Built-in adapter** (default): resolves messages from
  `Switchyard::LocalizationMap.instance`, a plain hash keyed by
  `Configuration.locale` (default `:en`) — no extra dependency needed.
- **I18n adapter**: selected automatically when your application loads the
  `i18n` gem (add it to your own Gemfile if you want I18n-backed lookups). It
  follows `I18n.locale`. Load `i18n` before the first message: Switchyard
  chooses the adapter once.

If your app needs something more advanced, you can swap in a
[custom localization adapter](#custom-adapter).

This example uses the built-in adapter:

```ruby
require "switchyard"

Switchyard::LocalizationMap.instance[:en] = {
  foo_action: {
    switchyard: {
      failures: { exceeded_api_limit: "Exceeded API limit" },
      successes: { api_call_ok: "All good" }
    }
  }
}

class FooAction
  extend Switchyard::Action
  expects :calls_left

  executed do |context|
    if context.calls_left.zero?
      context.fail!(:exceeded_api_limit)
    else
      context.succeed!(:api_call_ok)
    end
  end
end
```

With the I18n adapter, the failure message used here equates to:

```rb
I18n.t(:exceeded_api_limit, scope: "foo_action.switchyard.failures")
```

### Retrieving the message

After an action calls `fail!` or `succeed!`, read the translated text via:

```ruby
result = FooAction.execute(calls_left: 0)
puts result.message # Exceeded API limit

result = FooAction.execute(calls_left: 5)
puts result.message # All good
```

### Nested classes

Look‑ups follow the rules of ActiveSupport's `underscore`, just like Rails models inside modules:

```ruby
require "switchyard"

module PaymentGateway
  class CaptureFunds
    extend Switchyard::Action
    expects :paid

    executed do |context|
      context.fail!(:funds_not_available) unless context.paid
    end
  end
end
```

The message resolves to:

```rb
I18n.t(:funds_not_available,
       scope: "payment_gateway/capture_funds.switchyard.failures")
```

### Interpolation variables

With the I18n adapter, pass keywords for dynamic values. The built-in adapter
doesn't replace them.

`payment_gateway/capture_funds` is a single key, with the slash:

```yaml
# en.yml
en:
  payment_gateway/capture_funds:
    switchyard:
      failures:
        funds_not_available: "Unable to process your payment for account ending in %{last_four}"
```

```ruby
require "i18n"
require "switchyard"

I18n.load_path << File.expand_path("en.yml")

module PaymentGateway
  class CaptureFunds
    extend Switchyard::Action
    expects :paid

    executed do |context|
      unless context.paid
        context.fail!(:funds_not_available, last_four: "1234")
      end
    end
  end
end

puts PaymentGateway::CaptureFunds.execute(paid: false).message
# Unable to process your payment for account ending in 1234
```

### Custom adapter

Need a different lookup scheme? Subclass the I18n adapter and set it in the
configuration. This one changes the default scope to
`switchyard.failures.<class_path>`:

```ruby
require "i18n"
require "switchyard"

class MyLocalizer < Switchyard::I18n::LocalizationAdapter
  private

  def i18n_scope_from_class(action_class, type)
    class_path, root, outcome = super.split(".")
    "#{root}.#{outcome}.#{class_path}"
  end
end

Switchyard::Configuration.localization_adapter = MyLocalizer.new
```

`FooAction` now finds its message under the new scope:

```ruby
I18n.backend.store_translations(
  :en, switchyard: { failures: { foo_action: { exceeded_api_limit: "Too many calls" } } }
)

puts FooAction.execute(calls_left: 0).message # Too many calls
```

See the [I18n adapter specs](../spec/i18n_localization_adapter_spec.rb) for
more lookup examples.
