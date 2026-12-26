# Actions

An action takes a hash or a `Switchyard::Context` and returns a context.
You don't need an organizer to run one. Pass a hash to `execute`:

```ruby
require "switchyard"

class FindUser
  extend Switchyard::Action
  expects :name, :users
  promises :user

  executed do |ctx|
    user = ctx.users.find { |entry| entry[:name] == ctx.name }
    ctx.fail_and_return!("User not found") unless user
    ctx.user = user
  end
end

users = [{ id: 1, name: "Ada" }]
found = FindUser.execute(name: "Ada", users: users)
puts found.user[:id] # 1

missing = FindUser.execute(name: "Grace", users: users)
puts missing.message # User not found
```

`ctx.name` reads the input. A bare `name` here would read the class name.
If you extract a class method, pass the data it needs as arguments. The block
parameter `ctx` isn't available inside a separate method.

## Input and output keys

`expects` checks for keys before the block runs. `promises` checks for keys
after a successful action. The declarations make the keys available through
methods: `ctx.user = user` writes the same entry as `ctx[:user] = user`.

| Situation | Result |
| --- | --- |
| `FindUser.execute(name: "Ada")` omits `:users` | `Switchyard::ExpectedKeysNotInContextError` |
| A successful action omits a promised key | `Switchyard::PromisedKeysNotInContextError` |
| An action declares a key such as `:message` or `:size` that collides with an existing method | `Switchyard::ReservedKeysInContextError` |
| The search finds no user | A failed context, with no need to supply `:user` |

A key can exist with a `nil` value. Check values, types and business rules in
the action. Choose distinct names for declared keys. If an external payload
contains a reserved name, keep it inside a hash such as `ctx.payload[:size]`.

### Missing key or missing value?

Continue with `FindUser` above. A contract error means the caller didn't
supply the inputs the action declares. An empty directory, on the other hand,
is valid input. The action can report a failed search without throwing an
exception.

```ruby
begin
  FindUser.execute(name: "Ada")
rescue Switchyard::ExpectedKeysNotInContextError => error
  puts error.class # Switchyard::ExpectedKeysNotInContextError
end

result = FindUser.execute(name: "Ada", users: [])
puts result.failure?   # true
puts result.key?(:user) # false
```

In the [order import](organizers.md#import-an-order-line), `expects :row`
checks the outer key. The action still needs to check the fields inside it.

## Defaults

A default fills in a missing key, not a key whose value is `nil`. A callable
can read earlier keys. Declare one key per `expects` call when using `default:`.

```ruby
require "switchyard"

class BuildGreeting
  extend Switchyard::Action
  expects :name
  expects :salutation, default: "Hello"
  expects :greeting_text, default: ->(ctx) { "#{ctx[:salutation]}, #{ctx[:name]}!" }
  promises :greeting

  executed do |ctx|
    ctx.greeting = ctx.greeting_text
  end
end

puts BuildGreeting.execute(name: "Ada").greeting # Hello, Ada!
puts BuildGreeting.execute(name: "Ada", salutation: "Hi").greeting # Hi, Ada!
```

An [alias](organizers.md#key-aliases) also counts as a present key. Unknown
options or multiple keys with a default raise `Switchyard::UnusableExpectKeyDefaultError`
when Ruby defines the class.

See the [contract specs](../spec/action_expects_and_promises_spec.rb) or
[combine actions in an organizer](organizers.md).
