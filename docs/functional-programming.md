# Functional programming

You can use these types inside an action or on their own. Choose a type by
asking what the caller needs to know.

| Question | Type | Example |
| --- | --- | --- |
| Why did this operation fail? | `Result`: `Success` or `Failure` | A quantity is malformed or out of range. |
| Is there a value? | `Option`: `Some` or `None` | A product may be missing from a catalog. A price of zero is still a price. |
| Which of several shapes does the value have? | [Custom enum](#custom-enums) | A delivery can be collected, shipped or scheduled. |

The [order import](organizers.md#import-an-order-line) uses both `Result` and
`Option` in a single workflow.

## From a Result to a Context

A `Result` describes one calculation. The `Context` controls the workflow.
Returning a `Failure` from an `executed` block does **not** stop other actions.
Translate the failure into a [context failure](error-handling.md#stop-on-failure)
and write the successful value to a promised key.

```ruby
require "switchyard"

class ParseQuantity
  extend Switchyard::Action
  expects :text
  promises :quantity

  executed do |ctx|
    parsed = try! { Integer(ctx.text, 10) }
    ctx.fail_and_return!("Expected an integer") if parsed.failure?
    ctx.quantity = parsed.value
  end
end

puts ParseQuantity.execute(text: "12").quantity # 12
puts ParseQuantity.execute(text: "two").message # Expected an integer
```

`extend Switchyard::Action` provides the Result helpers to the action class.
The context also provides `ctx.Success`, `ctx.Failure`, `ctx.Some` and `ctx.None`.
The examples below import helpers explicitly so they work outside actions.

## Chain operations

`map` (also `and_then` or `>>`) calls a function on a success and expects
another `Result`. A failure passes through without calling the function.
`map_err` (also `or_else`) does the opposite. Use `fmap` for a plain value.

```ruby
require "switchyard"
include Switchyard::Prelude::Result

positive = ->(n) { n.positive? ? Success(n) : Failure("Not positive") }
double = ->(n) { Success(n * 2) }

puts (Success(3) >> positive >> double).value # 6
puts (Success(0) >> positive >> double).value # Not positive
puts Success(3).fmap { |n| n + 1 }.value      # 4
puts Failure("missing").or_else { Success(0) }.value # 0
```

`and` and `or` take an already computed `Result`. Prefer `and_then` and
`or_else` when the next operation should run only on one branch. `pipe`
receives the entire result, ignores the block's return value and preserves
the result. For lower-level operations, `bind` passes the inner value to a
function even on failure; use `map` for a chain that stops on failure.

### Pick the branch to transform

`fmap` keeps the original variant, even for a failure. `bind` can switch
variants. For a failed lookup, compare what happens to the same error code:

```ruby
require "switchyard"
include Switchyard::Prelude::Result

missing = Failure(404)
p missing.map { |code| Success(code) }      # Failure(404)
p missing.fmap { |code| code.to_s }         # Failure("404")
p missing.bind { |code| Success(code) }     # Success(404)
p missing.map_err { |code| Failure("HTTP #{code}") } # Failure("HTTP 404")

p Success(1).and(Success(2))              # Success(2)
p missing.or(Success(0))                  # Success(0)
p missing.and_then { raise "not called" } # Failure(404)
```

Ruby evaluates method arguments before the call. `missing.and(expensive_call)`
would still run `expensive_call`. The block passed to `and_then` above never
runs. The same distinction applies to `or` and `or_else` on success.

Wrapping a result in the same variant flattens it. `to_s` shows just the
payload, so use `inspect` or `p` when you need to see which variant you have.

```ruby
require "switchyard"
include Switchyard::Prelude::Result

p Success(Success(1)) # Success(1)
p Failure(Failure(1)) # Failure(1)
puts Failure(1).to_s  # 1
```

### Exceptions

`map` doesn't rescue exceptions. `try!` wraps a plain return value in
`Success` and captures `StandardError` as `Failure`. Use `try` on a result
when the next function already returns a result but might raise.

```ruby
require "switchyard"
include Switchyard::Prelude::Result

parsed = try! { Integer("bad", 10) }
puts parsed.failure?    # true
puts parsed.value.class # ArgumentError

result = Success("5").try { |text| Success(Integer(text, 10)) }
result.pipe { |r| puts r.value } # 5
```

## Name intermediate results

If several steps need the same intermediate value, use `in_sequence` from
[Deterministic](https://github.com/pzol/deterministic). `get` unwraps a success
and binds the value by name. `let` binds an ordinary Ruby value. `and_then`
checks a result without binding it. A failure in `get` or `and_then` ends the
sequence. `observe` is for side effects; its return value is ignored. Finish
with `and_yield`, which returns the final result.

```ruby
require "switchyard"

class LineTotal
  include Switchyard::Prelude

  def call(text, unit_price, audit)
    in_sequence do
      get(:quantity) { try! { Integer(text, 10) } }
      and_then { quantity.positive? ? Success(quantity) : Failure("Not positive") }
      let(:amount) { quantity * unit_price }
      observe { audit << amount }
      and_yield { Success(amount) }
    end
  end
end

audit = []
puts LineTotal.new.call("3", 5, audit).value # 15
puts LineTotal.new.call("0", 5, audit).value # Not positive
p audit # [15]
```

The second call stops at `and_then`, before `observe` can append anything.
See the [sequencer specs](../spec/lib/deterministic/sequencer_spec.rb) for
examples with multiple named results.

## Pattern matching

Use Ruby's `case/in` to unpack variants. Switchyard also supports `match`
with guards. Its first matching branch wins. Cover every variant, including
one you don't expect to receive, and provide a fallback for failed guards.
An incomplete match raises `Switchyard::Enum::MatchError`.

```ruby
require "switchyard"
include Switchyard::Prelude::Result

result = Success(2)
case result
in Switchyard::Result::Success[value] then puts value
in Switchyard::Result::Failure[error] then warn error.to_s
end

label = result.match do
  Success(where { n.positive? }) { |n| "positive: #{n}" }
  Success() { "not positive" }
  Failure() { |error| error.to_s }
end
puts label # positive: 2
```

The guard can refer to its branch's block parameters. It runs with a
different `self`, so use an explicit receiver for external methods.

## Optional values

`Some` holds a non-nil value. `Some(nil)` raises `ArgumentError`; use `None`
instead. `Option.some?` treats only `nil` as absent. `Option.any?` also
treats empty strings, arrays and hashes as absent. Both return an option.

```ruby
require "switchyard"
include Switchyard::Prelude::Option

p Option.some?([]).value_or("missing") # []
puts Option.any?([]).value_or("missing") # missing
puts Some(2).fmap { |n| n * 3 }.value    # 6
puts None.map { |n| Some(n + 1) }.none?  # true
puts Option.try! { Some(Integer("bad", 10)) }.none? # true
```

`fmap` transforms the contained value. `map` expects an option back. Neither
runs its block on `None`. Use `value_or` instead of reading `value` on `None`.
`Option.try!` returns the block's result unchanged or `None` on `StandardError`.
Use `try!` from the Result helpers instead if you need the exception.

### Match an optional price

Use a guard when a present value needs special treatment. A missing price
and a free product mean different things. A second `Some` handles every
price that fails the guard.

```ruby
require "switchyard"
include Switchyard::Prelude::Option

[nil, 0, 350].each do |price|
  label = Option.some?(price).match do
    Some(where { cents.zero? }) { |cents| "Free" }
    Some() { |cents| "#{cents} cents" }
    None() { "Price unavailable" }
  end
  puts label
end
```

```text
Price unavailable
Free
350 cents
```

See the [Option specs](../spec/lib/deterministic/option_spec.rb) for more
guards. If your code used the removed `Maybe` and `Null`, see
[Move from Maybe and Null to Option](#move-from-maybe-and-null-to-option).

## Custom enums

Define a variant for each possible shape of a value. `Switchyard.impl` adds
methods shared by all variants. In a `match` block, accept one parameter per
field or omit parameters if you don't need the values.

```ruby
require "switchyard"

Threenum = Switchyard.enum do
  Nullary()
  Unary(:a)
  Binary(:a, :b)
end

Switchyard.impl(Threenum) do
  def sum
    match do
      Nullary() { 0 }
      Unary()   { |a| a }
      Binary()  { |a, b| a + b }
    end
  end

  def +(other)
    sum + other.sum
  end
end

p Threenum.variants.sort # [:Binary, :Nullary, :Unary]
puts Threenum.Nullary + Threenum.Unary(1) # 1
puts Threenum.Binary(2, 3).sum # 5
```

### Match from outside the enum

Inside `sum`, the variant is the receiver. You can also pass it explicitly
to `Threenum.match`. This lets the caller decide what each shape means
without adding another method to the enum. Continue with `Threenum` above:

```ruby
pair = Threenum.Binary(2, 3)
product = Threenum.match(pair) do
  Nullary() { 1 }
  Unary() { |n| n }
  Binary(where { a.is_a?(Integer) && b.is_a?(Integer) }) { |a, b| a * b }
  Binary() { raise ArgumentError, "Expected two integers" }
end
puts product # 6
```

Both forms unpack the fields in declaration order. The guard names `a` and
`b` come from the branch parameters. Use `Integer` rather than the old
`Fixnum` constant.

For more examples see the [enum specs](../spec/readme_spec.rb). To replace
the removed `Maybe` and `Null`, see the next section.

## Move from Maybe and Null to Option

Switchyard no longer includes `Maybe()`, `Null` or the `some?` and `null?`
methods on every object. Remove any `require` of `switchyard/functional/maybe`
or `switchyard/functional/null`, and wrap the value with `Option.some?`.

This example handles a missing user, a user without a name and Ada. The name
can be nil too, so the block returns an option and the chain uses `map`.

```ruby
require "switchyard"

User = Struct.new(:name)
[nil, User.new(nil), User.new("Ada")].each do |user|
  name = Switchyard::Option.some?(user).map { |u| Switchyard::Option.some?(u.name) }
  puts name.value_or("anonymous")
end
```

```text
anonymous
anonymous
Ada
```

`Option` isn't a drop-in replacement. Check these differences in your code:

| Before | With `Option` |
| --- | --- |
| `Maybe(5)` returned `5` | `Option.some?(5)` returns `Some(5)`. Read the value with `value_or`. |
| `Maybe(user).name` returned `nil` for a nil name | `fmap` raises `ArgumentError` when its block returns `nil`. Use `map` as above. |
| `Maybe(x).name` called `name` on `x`, or returned `Null` | An option answers with its own methods, such as `name`, `==`, `empty?` and `map`: `None.name` is `"None"` and `Option.some?([]).empty?` is `false`. A method that it doesn't have raises `NoMethodError`. Call the methods of the value inside the block. |
| `"a" + Maybe(nil)` returned `"a"` | An option doesn't convert implicitly to a string or an array: this raises `TypeError`. Use `value_or("")` or `value_or([])`. Interpolation and `to_s` work, and give an empty string for `None`. |
| `x.null?` and `x.some?` worked on every object | Use `none?` and `some?` on an option, or `x.nil?`. A plain `nil` answered `false` to `null?`. |
| `Null.mimic(SomeClass)` | There is no replacement. |

For the other APIs deprecated in 6.0, see the
[6.0 migration notes](../CHANGELOG.md#600---2026-07-03).
