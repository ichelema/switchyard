# Actions

## Your first action

An action is a small, self-contained unit of work. It declares the data it needs with `expects` and the data it produces with `promises`.

```ruby
require "switchyard"

FAKEDB = {
  1 => { name: "Ada" }
}.freeze

class GetUser
  extend Switchyard::Action

  expects :name
  promises :user

  executed do |ctx|
    user = FAKEDB.find { |_id, data| data[:name] == ctx.name }

    ctx.fail_and_return!("Name not found in DB") unless user

    ctx.user = user
  end
end
```

You can execute an action directly without an organizer:

```ruby
["Ada", "Foo"].each do |name|
  result = GetUser.execute(name: name)

  if result.success?
    _id, user = result.user

    puts "Welcome, #{user[:name]}!"
  else
    puts "Authentication failed: #{result.message}"
  end
end
```

```text
Welcome, Ada!
Authentication failed: Name not found in DB
```

`expects :name` defines the input contract of the action. Before execution, Switchyard verifies that `name` is present in the context.

`promises :user` defines its output contract. When the action completes successfully, it must add `user` to the context.

If no matching user exists, `fail_and_return!` marks the context as failed and immediately stops the action.

Always read a key through the context, as in `ctx.name`. Inside the block, `name` alone is the name of the class.

## Expects and Promises

Two handy macros define the contract of every action:

| Macro      | Purpose                                                         |
| ---------- | --------------------------------------------------------------- |
| `expects`  | Declares which keys **must** be present before the action runs. |
| `promises` | Declares which keys **must** exist after the action finishes.   |

If either rule is violated, Switchyard raises a dedicated exception: `Switchyard::ExpectedKeysNotInContextError` or `Switchyard::PromisedKeysNotInContextError`. For example, with the `GetUser` action above:

```ruby
begin
  GetUser.execute({})
rescue Switchyard::ExpectedKeysNotInContextError => error
  puts error.message # expected :name to be in the context during GetUser
end
```

The macros check that the key is there, not its value: a key can be `nil`.

### Basic usage

```ruby
require "switchyard"

class FooAction
  extend Switchyard::Action

  expects   :baz
  promises  :bar

  executed do |context|
    baz = context.fetch(:baz)   # guaranteed to be present
    context[:bar] = baz + 2     # fulfils the promise
  end
end

puts FooAction.execute(baz: 1)[:bar]
```

```text
3
```

### Built‑in readers and writers

The macros do more than validation:

- `expects` adds an accessor reader, so you can reference keys directly.
- `promises` adds an accessor writer, so you can assign without touching the hash.

Refactored, the action is cleaner:

```ruby
require "switchyard"

class FooAction
  extend Switchyard::Action

  expects   :baz
  promises  :bar

  executed do |context|
    context.bar = context.baz + 2
  end
end

puts FooAction.execute(baz: 1).bar # 3
```

The context already has methods such as `message` and `size`. A key with one of these names raises `Switchyard::ReservedKeysInContextError`, so choose another name.

Want to see it in practice? Check out [this spec](../spec/action_expects_and_promises_spec.rb) test file.

### Default values for expected keys

An expected key can declare a `default`, used when the key is missing from the
context (also when the action runs inside an organizer). The default can be a
static value or a lambda receiving the context:

```ruby
require "switchyard"

class GreetsSomeoneAction
  extend Switchyard::Action

  expects :name
  expects :greeting, default: "Hello"
  expects :sentence, default: ->(ctx) { "#{ctx[:greeting]}, #{ctx[:name]}!" }

  executed do |context|
    puts context.sentence
  end
end

GreetsSomeoneAction.execute(name: "Rick")                 # Hello, Rick!
GreetsSomeoneAction.execute(name: "Rick", greeting: "Hi") # Hi, Rick!
```

Note that `expects` accepts a single key when a default is given, and any
keyword other than `default` raises `Switchyard::UnusableExpectKeyDefaultError`
at class definition time. A key that is `nil`, or that is already reachable
through an [alias](02-organizers.md#key-aliases), is considered present, so its
default is not applied.
