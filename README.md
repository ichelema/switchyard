# Switchyard

<p align="center">
  <img src="resources/Logo.png" alt="Switchyard logo" width="180">
</p>

<p align="center"><em>Make complex Ruby workflows readable</em></p>

<div align="center">

[![Gem Version](https://img.shields.io/gem/v/switchyard.svg)](https://rubygems.org/gems/switchyard)
[![Ruby >= 3.1](https://img.shields.io/badge/Ruby-%3E%3D%203.1-CC342D.svg)](https://www.ruby-lang.org/)
[![CI Tests](https://github.com/ichelema/switchyard/actions/workflows/project-build.yml/badge.svg)](https://github.com/ichelema/switchyard/actions/workflows/project-build.yml)
[![Codecov](https://codecov.io/gh/ichelema/switchyard/branch/master/graph/badge.svg)](https://app.codecov.io/gh/ichelema/switchyard)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](https://opensource.org/licenses/MIT)
[![Download Count](https://img.shields.io/gem/dt/switchyard)](https://rubygems.org/gems/switchyard)

</div>

Switchyard is a Ruby gem that runs small actions in order. Each action declares
what it needs and what it produces. If one fails, the remaining actions don't run.

Use it when you want to see the steps of a workflow in one place and test them
separately. For a single calculation, a Ruby method is usually enough.

## Why Switchyard?

A service method tends to grow: validation, lookups, conditions and error
handling end up in one place. Switchyard splits that work, and you get both
sides at once:

- **Readable orchestration** — the organizer lists the steps, without callbacks or nested conditionals.
- **Confident logic** — inside an action, errors are values (`Result`, `Option`), so every step has a visible outcome.
- **Controlled short-circuiting** — stop on failure, or skip the remaining actions while the result stays successful.
- **Recoverable workflows** — rollback handlers undo completed work when a later action fails.

| Inside an action | LightService | Switchyard |
| --- | --- | --- |
| Stop the workflow with a message | ✓ | ✓ |
| Errors as values: `Result`, chained with `>>` | | ✓ |
| Exceptions turned into values: `try!` | | ✓ |
| Missing values without `nil`: `Option` | | ✓ |
| Pattern matching on results and custom enums | | ✓ |
| Steps that use earlier results by name: `in_sequence` | | ✓ |

## Features

- Runs a workflow as small actions, in the order the organizer lists them, on a shared context.
- Checks the keys that each action declares with `expects` and `promises`, and raises when one is missing.
- Stops at the first failure, or skips the remaining actions while the result stays successful.
- Undoes completed actions with the rollback handlers you define.
- Provides organizer steps for conditions and loops, such as `reduce_if`, `reduce_case` and `iterate`.
- Provides hooks before, after and around each action, and can log every step.
- Provides `Result` and `Option` with chaining and pattern matching, also outside actions.
- Translates messages with a built-in adapter or with I18n.

## Requirements

- Ruby 3.1 or newer.
- The `logger` gem, which ships with Ruby.

## Setup

To install _with_ security, run:

```sh
# 💡 Skip this line if you already have the public certificate installed.
gem cert --add <(curl --compressed --location https://ichelema.it/gems.pem)
gem install switchyard --trust-policy HighSecurity
```

To install _without_ security, run:

```sh
gem install switchyard
```

You can also add the gem directly to your project:

```sh
bundle add switchyard
```

Once the gem is installed, you only need to require it:

```ruby
require "switchyard"
```

## Usage

Save this as `login.rb`:

```ruby
require "json"
require "switchyard"

# A real application stores password hashes.
USERS = {
  "ada" => { :name => "Ada", :password => "engine", :nickname => "Countess" },
  "alan" => { :name => "Alan", :password => "enigma", :nickname => nil }
}.freeze

# The workflow: which steps run, in which order.
class Login
  extend Switchyard::Organizer

  def self.call(request)
    with(:request => request).reduce(Authenticate, Greet)
  end
end

# The logic: a chain that stops at the first Failure.
class Authenticate
  extend Switchyard::Action
  expects :request
  promises :user

  executed do |ctx|
    case parse(ctx.request) >> method(:complete) >> method(:find) >> method(:check)
    in Switchyard::Result::Success[user] then ctx.user = user
    in Switchyard::Result::Failure[error] then ctx.fail!(error)
    end
  end

  def self.parse(json)
    try! { JSON.parse(json, :symbolize_names => true) }.map_err { Failure("Not a JSON request") }
  end

  def self.complete(login)
    missing = %i[name password].find { |key| login[key].to_s.empty? }
    missing ? Failure("The #{missing} is missing") : Success(login)
  end

  def self.find(login)
    user = USERS[login[:name].downcase]
    user ? Success([user, login[:password]]) : Failure("Unknown user: #{login[:name]}")
  end

  def self.check((user, password))
    user[:password] == password ? Success(user) : Failure("Wrong password")
  end
end

class Greet
  extend Switchyard::Action
  expects :user
  promises :greeting

  executed do |ctx|
    nickname = Switchyard::Option.some?(ctx.user[:nickname]) # Some or None, never nil
    ctx.greeting = "Welcome, #{nickname.value_or(ctx.user[:name])}!"
  end
end

[
  '{"name": "Ada", "password": "engine"}',
  '{"name": "Alan", "password": "enigma"}',
  "name=Ada",
  '{"name": "Ada"}',
  '{"name": "Bob", "password": "x"}',
  '{"name": "Ada", "password": "x"}'
].each do |request|
  ctx = Login.call(request)
  puts ctx.success? ? ctx.greeting : ctx.message
end

p Authenticate.complete(:name => "Ada") # each step is a function you can test alone
```

```sh
ruby login.rb
```

```text
Welcome, Countess!
Welcome, Alan!
Not a JSON request
The password is missing
Unknown user: Bob
Wrong password
Failure("The password is missing")
```

The last four requests stop in `Authenticate`. `Greet` never runs.
The same rule applies to longer workflows:

![Actions 1 and 2 succeed, action 3 fails, and action 4 is skipped.](resources/execution-flow-failed.gif)

Three rules to remember:

- `fail_and_return!` stops the action at once. `fail!` marks the failure but lets the block finish.
- A `Failure` returned from the block does not stop the workflow. Call `ctx.fail!` or `ctx.fail_and_return!`.
- `with` creates a context for each call. Don't share a live context across threads.

## Examples

Each file in [`examples`](examples) is a complete program about a bookshop. It ends with the output it prints, after `__END__`. To run one from a checkout:

```sh
ruby -Ilib examples/01_basic_pipeline.rb
```

| Example | Shows |
| --- | --- |
| [01_basic_pipeline](examples/01_basic_pipeline.rb) | two actions and an organizer: a valid order, an empty cart and an unknown book |
| [02_result_chain](examples/02_result_chain.rb) | a `Result` chain with `>>`, `try!`, `map_err` and `pipe` |
| [03_option_handling](examples/03_option_handling.rb) | an optional coupon with `Option`, `Some` and `None` |
| [04_enum_match](examples/04_enum_match.rb) | an order status as a custom enum, with `impl` and an exhaustive `match` |
| [05_conditional_steps](examples/05_conditional_steps.rb) | `reduce_if`, `reduce_if_else` and `reduce_case` |
| [06_iteration](examples/06_iteration.rb) | `iterate` over the cart, then `reduce_until` |
| [07_sequence](examples/07_sequence.rb) | `in_sequence`: steps that use earlier results by name |
| [08_rollback](examples/08_rollback.rb) | stock restored by `rolled_back` when the payment fails |
| [09_hooks](examples/09_hooks.rb) | `before_actions`, `after_actions` and `around_each` |
| [10_callback](examples/10_callback.rb) | `with_callback`: an action that runs steps for each item it reads |

## Development

To contribute, run:

```sh
git clone https://github.com/ichelema/switchyard
cd switchyard
bundle install
```

## Tests

To test, run:

```sh
bundle exec rspec spec
```

To check the style before a pull request, run:

```sh
bundle exec rubocop
```

## Coverage

Coverage data is collected with [SimpleCov](https://github.com/simplecov-ruby/simplecov) in CI, which fails under 98% of the lines, or under 90% in one file. To create the report in `coverage/`, run:

```sh
RUN_COVERAGE_REPORT=true bundle exec rspec spec
```

The report is `coverage/coverage.xml`, in Cobertura format. The specs and `vendor/` are not counted.

## Documentation

The API documentation of the last release is at [ichelema.github.io/switchyard](https://ichelema.github.io/switchyard/).

<a href="https://ichelema.github.io/switchyard/"><img src="site/documentation.png" width="600" alt="Home page of the API documentation"></a>

The guides show how to use each part of the gem:

- [Actions](docs/01-actions.md) — run one step, declare keys and supply defaults.
- [Organizers](docs/02-organizers.md) — compose steps, branch, iterate and use hooks.
- [Error handling](docs/05-error-handling.md) — stop, skip or roll back a workflow.
- [Functional programming](docs/06-functional-programming.md) — chain results, match patterns and handle missing values.
- [Configuration](docs/08-configuration.md) — log actions and translate messages.
- [Testing](docs/07-testing.md) — test a workflow or build a context for one action.

Upgrading from `functional-light-service`? See the [7.0 migration notes](CHANGELOG.md#700---2026-07-30).

To generate the API documentation into `doc/`, run:

```sh
bundle exec yard doc
```

## [License](LICENSE)

## [Versions](CHANGELOG.md)

## Credits

- Built on [LightService](https://github.com/adomokos/light-service) by Attila Domokos and [Deterministic](https://github.com/pzol/deterministic) by Piotr Zolnierek.
- Engineered by [Michele Boscolo](https://github.com/ichelema).
