# Configuration

Set application-wide options during startup. An organizer can override the
logger for its own workflow.

## Logging

The default logger writes nowhere. To see which actions run, their expected
and promised keys, and when an action fails or skips the remaining steps,
send logs to standard output:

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

### Read a trace

Switchyard logs the organizer, successful actions, declared keys and skips
at `INFO`. A failed action and its message appear at `WARN`. This example
uses a formatter without timestamps so the two runs are easy to compare.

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

Use [organizer hooks](organizers.md#hooks-and-timing) to time actions or
record application-specific events without changing the actions.

## Localization

`fail!` and `succeed!` accept strings or symbols. Strings pass through
unchanged. The localization adapter looks up symbols using the action name
and outcome. Read the translated text from `context.message`.

### Built-in adapter

When the application hasn't loaded I18n, Switchyard uses `LocalizationMap`.
The default locale is `:en`. This example needs no extra dependencies:

```ruby
require "switchyard"

Switchyard::Configuration.locale = :en
Switchyard::LocalizationMap.instance[:en] = {
  check_quota: {
    switchyard: {
      failures: { limit: "Quota exceeded" },
      successes: { available: "Quota available" }
    }
  }
}

class CheckQuota
  extend Switchyard::Action
  expects :remaining

  executed do |ctx|
    if ctx.remaining.positive?
      ctx.succeed!(:available)
    else
      ctx.fail!(:limit)
    end
  end
end

puts CheckQuota.execute(remaining: 0).message # Quota exceeded
puts CheckQuota.execute(remaining: 2).message # Quota available
```

### I18n and interpolation

Add `i18n` to your application and load it before the first localization
lookup. Switchyard caches the adapter it selects. I18n uses its own locale
and supports interpolation. Run this example separately from the previous one.

For a nested action, Switchyard converts `PaymentGateway::CaptureFunds`
to the single key `payment_gateway/capture_funds`. Save this as `en.yml`:

```yaml
en:
  payment_gateway/capture_funds:
    switchyard:
      failures:
        declined: "Payment declined for account ending in %{last_four}"
```

Run the following from the directory containing `en.yml`:

```ruby
require "i18n"
require "switchyard"

I18n.load_path << File.expand_path("en.yml")
I18n.locale = :en

module PaymentGateway
  class CaptureFunds
    extend Switchyard::Action
    expects :last_four

    executed do |ctx|
      ctx.fail!(:declined, last_four: ctx.last_four)
    end
  end
end

puts PaymentGateway::CaptureFunds.execute(last_four: "1234").message
# Payment declined for account ending in 1234
```

### Custom scope

To change the lookup path, subclass the I18n adapter. For example, this puts
the outcome before the action name, as in `switchyard.failures.check_quota`.

```ruby
require "i18n"
require "switchyard"

class MyLocalizer < Switchyard::I18n::LocalizationAdapter
  OUTCOMES = { failure: "failures", success: "successes" }.freeze

  private

  def i18n_scope_from_class(action_class, type)
    action = action_class.name.gsub("::", "/").gsub(/([a-z\d])([A-Z])/, '\1_\2').downcase
    "switchyard.#{OUTCOMES.fetch(type)}.#{action}"
  end
end

Switchyard::Configuration.localization_adapter = MyLocalizer.new
```

See the [I18n adapter specs](../spec/i18n_localization_adapter_spec.rb) for
more lookup examples.
