# Error handling

Switchyard can stop a workflow in two different ways:

1. **Fail the context** — stops the pipeline and marks the result as failed.
2. **Skip the remaining actions** — stops the pipeline while keeping the result successful.

## Failing the Context

When an action encounters an unrecoverable error, call `context.fail!` to mark the context as failed (`context.failure? #=> true`) and abort the pipeline:

![Execution flow: actions 1 and 2 succeed, action 3 fails, action 4 is skipped and the context ends up failed](../resources/execution-flow-failed.gif)

You can pass an optional message to describe what went wrong:

```rb
context.fail!("Authentication failed")
```

The current action can finish its execution, but the organizer will skip every remaining action and return the failed context to the caller.

When the action must stop immediately, use `context.fail_and_return!`:

```rb
context.fail_and_return!("Authentication failed")
```

It marks the context as failed and exits the current `executed` block, ensuring that no subsequent code inside the action is executed.

For example, `CheckPassword` stops authentication when the provided password does not match the user's password.

```ruby
require "switchyard"

class CheckPassword
  extend Switchyard::Action

  expects :user, :password
  promises :authenticated

  executed do |context|
    _user_id, user_data = context.user

    unless user_data[:password] == context.password
      context.fail_and_return!("Password is not correct")
    end

    context.authenticated = true
  end
end

user = [1, { name: "Ada", password: "engine" }]
puts CheckPassword.execute(user:, password: "engine").authenticated # true

result = CheckPassword.execute(user:, password: "wrong")
puts result.failure?            # true
puts result.message             # Password is not correct
puts result.key?(:authenticated) # false
```

If the password is invalid, the action stops immediately, the context is marked as failed, and every remaining action in the organizer is skipped. Check `success?` or `failure?` before you read a promised key: the action that produces it may not have run.

A missing expected key is not a failure of the workflow: it raises a [contract error](01-actions.md#expects-and-promises).

## Skip the Remaining Actions

To short‑circuit the pipeline without marking the context as failed, call `context.skip_remaining!`. It behaves like `fail!`, but the context remains **successful**, so downstream code can still treat the result as OK.

Typical use case: you run the first few actions, perform a check, and if everything is already fine you can avoid processing the rest.

![Execution flow: actions 1 and 2 succeed, action 3 calls skip_remaining!, action 4 is never executed and the context stays successful](../resources/execution-flow-skip.gif)

```ruby
require "switchyard"

Order = Struct.new(:notified) do
  alias_method :already_notified?, :notified
end

class CheckOrderStatus
  extend Switchyard::Action
  expects :order

  executed do |context|
    if context.order.already_notified?
      context.skip_remaining!("Notification already sent")
    end
  end
end

class NotifyCustomer
  extend Switchyard::Action
  expects :order

  executed { |context| context.order.notified = true }
end

class SendNotification
  extend Switchyard::Organizer

  def self.call(order)
    with(order:).reduce(CheckOrderStatus, NotifyCustomer)
  end
end

result = SendNotification.call(Order.new(true))
puts result.success? # true
puts result.message  # Notification already sent
```

## Skipping Everything, Including Nested Scopes

`skip_remaining!` is scoped: constructs like `reduce_if` or `iterate` reset it
at their boundary, so it only exits the **current** scope. When you need to stop
the whole organizer from inside a nested construct, use
`context.skip_all_remaining!` — it is never reset, so every remaining step (in
the current scope and in the outer ones) is skipped while the context stays
successful.

Both calls below encounter a blank row. The first one goes on with the next row
and runs the final step. The second one skips both:

```ruby
require "switchyard"

class CheckRow
  extend Switchyard::Action
  expects :row, :stop_at_blank

  executed do |context|
    if context.row.empty?
      if context.stop_at_blank
        context.skip_all_remaining!("End of input")
      else
        context.skip_remaining!("Blank row")
      end
    end
  end
end

class ReadRows
  extend Switchyard::Organizer

  def self.call(rows:, stop_at_blank:)
    with(rows:, stop_at_blank:, accepted: [], finished: false).reduce(
      iterate(:rows, [CheckRow, execute { |ctx| ctx[:accepted] << ctx[:row] }]),
      execute { |ctx| ctx[:finished] = true }
    )
  end
end

rows = ["A", "", "B"]
[false, true].each do |stop_at_blank|
  result = ReadRows.call(rows:, stop_at_blank:)
  p [result.success?, result[:accepted], result[:finished]]
end
```

```text
[true, ["A", "B"], true]
[true, ["A"], false]
```

See the [nested skip specs](../spec/acceptance/skip_all_remaining_spec.rb) for more cases.

## Error Codes

Sometimes you need more structure than a free‑text error message.
`fail!` and `fail_and_return!` accept an `error_code:` keyword so you can branch on well‑defined codes later.

```ruby
require "switchyard"

class FooAction
  extend Switchyard::Action
  expects :service, :entity

  executed do |context|
    unless context.service.call
      context.fail_and_return!(
        "Service call failed",
        error_code: 1001
      )
    end

    unless context.entity.save
      context.fail_and_return!(
        "Saving the entity failed",
        error_code: 2001
      )
    end
  end
end

class FooOrganizer
  extend Switchyard::Organizer

  def self.call(service:, entity:)
    with(service:, entity:).reduce(FooAction)
  end
end
```

Use `fail_and_return!` when an action has more than one check. With `fail!` the
action would go on and save the entity, and a second `fail!` would replace the
message and the code of the first one.

The caller can then react to specific codes:

```ruby
Entity = Struct.new(:save)
result = FooOrganizer.call(service: -> { true }, entity: Entity.new(false))

case result.error_code
when 1001 then puts "retry later"
when 2001 then puts "alert the ops team"
end
# alert the ops team
```

A code stays the same when the [message is translated](08-configuration.md#localizing-messages).

## Action Rollback

Sometimes an action must **undo** its work if a later step fails.
Example: one action saves records to the database, the next calls an external
API. If the API call blows up, you want to delete the records you just saved.
That's exactly what the `rolled_back` macro is for.

```ruby
require "switchyard"

class SaveEntities
  extend Switchyard::Action
  expects :user

  executed do |context|
    context.user.save!
  end

  rolled_back do |context|
    context.user.destroy
  end
end
```

Trigger a rollback by calling `context.fail_with_rollback!`.
Rollback begins with the failing action and walks back through the already
executed actions in reverse order.

```ruby
class CallExternalApi
  extend Switchyard::Action
  expects :user, :api

  executed do |context|
    accepted = context.api.call(context.user)

    context.fail_with_rollback!("Error when calling external API") unless accepted
  end
end

class RegisterUser
  extend Switchyard::Organizer

  def self.call(user:, api:)
    with(user:, api:).reduce(SaveEntities, CallExternalApi)
  end
end

class User
  def save!
    puts "saved"
  end

  def destroy
    puts "destroyed"
  end
end

result = RegisterUser.call(user: User.new, api: ->(_user) { false })
puts result.message
```

```text
saved
destroyed
Error when calling external API
```

Only `fail_with_rollback!` starts a rollback: `fail!`, `fail_and_return!` and
ordinary exceptions don't.

Declaring `rolled_back` is optional. If an action makes no persistent changes,
there's nothing to undo—skip it.

### Using rollbackable actions standalone

When an action is executed outside an organizer via `.execute`, any
`fail_with_rollback!` will raise a `Switchyard::FailWithRollbackError` (an
organizer needs the exception to traverse the chain).

If you don't want to wrap the call in `begin … rescue`, check whether the
action is running inside an organizer: `context.organized_by` is the organizer
class, or `nil` if you run the action on its own.

```ruby
require "switchyard"

class FooAction
  extend Switchyard::Action

  executed do |context|
    if context.organized_by.nil?
      context.fail!("Foo failed")
    else
      context.fail_with_rollback!("Foo failed")
    end
  end
end

puts FooAction.execute.message # Foo failed
```

For a full example, see [this acceptance test](../spec/acceptance/rollback_spec.rb).
