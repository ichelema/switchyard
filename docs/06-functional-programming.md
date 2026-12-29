# Functional programming

Switchyard lets you write **confident**, side-effect-aware Ruby by offering
monads and algebraic data types (ADTs) you can compose and pattern-match without
boilerplate. Use them inside an action or in any Ruby code.

## Pattern Overview

| Monad / ADT | When to use it | Typical flow control |
| --- | --- | --- |
| **Result** (`Success` / `Failure`) | An operation can **succeed or fail** and the *value matters* either way. | Short-circuit on the first `Failure`. |
| **Option** (`Some` / `None`) | An operation may return **a value or nothing**, and *why it's missing doesn't matter*. Think collections or cache hits. | Skip the steps after a `None`, then give a default with `value_or`. |
| **Enums** (custom ADTs) | Define your own tagged unions when the built-ins don't fit. | Full pattern-matching support. |

## Usage

The examples need these lines first. An action already has `Success`, `Failure`
and `try!`.

```ruby
require "switchyard"
include Switchyard::Prelude         # Success, Failure, try! and in_sequence
include Switchyard::Prelude::Option # Some, None and Option
```

### Result – Success / Failure

```ruby
Success(1).to_s                        # => "1"
Success(Success(1))                    # => Success(1)

Failure(1).to_s                        # => "1"
Failure(Failure(1))                    # => Failure(1)
```

#### Mapping and binding

```ruby
Success(1).fmap { |v| v + 1 }                     # => Success(2)
Failure(1).bind { |v| Success(v - 1) }            # => Success(0)

Success(1).map     { |n| Success(n + 1) }         # => Success(2)
Failure(1).map_err { |n| Success(n + 1) }         # => Success(2)
```

The block of `fmap` returns a plain value, the other blocks return a `Result`.
`map` skips a `Failure`, and `map_err` skips a `Success`.

#### Flow helpers

```ruby
Success(1).and Success(2)                         # => Success(2)
Success(1).and_then { Success(2) }                # => Success(2)

Failure(1).or Success(99)                         # => Success(99)
Failure(1).or_else { |n| Success(n + 1) }         # => Success(2)
```

#### Exception capturing

```ruby
try! { 1 }                             # => Success(1)
try! { raise "hell" }                  # => Failure(#<RuntimeError: hell>)
```

### Result Chaining

You can easily chain the execution of several operations. Here we got some nice function composition.
The method must be a unary function, i.e. it always takes one parameter - the value of the previous
step, which is passed from call to call.

The following aliases are defined

```rb
alias :>> :map
alias :and_then :map
alias :or_else :map_err
```

`<<` is deprecated: use `pipe`.

This allows the composition of procs or lambdas and thus allow a clear definition of a pipeline.

```ruby
validate = ->(params) { params.key?(:id) ? Success(params) : Failure("no id") }
build_request = ->(params) { Success("GET /orders/#{params[:id]}") }
send_request = ->(request) { Success("#{request}: 200 OK") }

Success({ id: 7 }) >>
  validate >>
  build_request >>
  send_request                         # => Success("GET /orders/7: 200 OK")
```

`pipe` passes the whole result to a function, ignores what it returns, and goes on with the same
result. Use it for a side effect, such as a log:

```ruby
log = []

(Success({ id: 7 }) >> validate >> build_request)
  .pipe { |result| log << result.value } >>
  send_request                         # => Success("GET /orders/7: 200 OK")

log                                    # => ["GET /orders/7"]
```

Chaining works with blocks (`#map` is an alias for `#>>`)

```ruby
Success(1).map { |n| Success(n + 1) }  # => Success(2)
```

it also works with lambdas

```ruby
Success(1) >> ->(n) { Success(n + 1) } >> ->(n) { Success(n + 1) } # => Success(3)
```

and it will break the chain of execution, when it encounters a `Failure` on its way

```ruby
def works(value)
  Success(1)
end

def breaks(value)
  Failure(2)
end

def never_executed(value)
  Success(99)
end

Success(0) >> method(:works) >> method(:breaks) >> method(:never_executed) # => Failure(2)
```

`#map` aka `#>>` will not catch any exceptions raised. If you want automatic exception handling, `#try` will catch an error and wrap it with a failure

```ruby
def error(value)
  raise "error #{value}"
end

Success(1).try(method(:error))         # => Failure(#<RuntimeError: error 1>)
```

#### Complex Example in a Builder Action

A `Failure` that an action returns does **not** stop the workflow. Pass its value to
[`fail_and_return!`](05-error-handling.md#failing-the-context), and write the value of a `Success` in a
promised key.

```ruby
class Foo
  extend Switchyard::Action
  expects :params
  promises :answer

  executed do |ctx|
    result = Success(ctx.params) >> method(:validate) >> method(:sum)
    ctx.fail_and_return!(result.value) if result.failure?
    ctx.answer = result.value
  end

  def self.validate(params)
    params.empty? ? Failure("no params") : Success(params.compact)
  end

  def self.sum(clean_params)
    Success(clean_params.sum)
  end
end

class Bar
  extend Switchyard::Organizer

  def self.call(params)
    with(:params => params).reduce(Foo)
  end
end

Bar.call([1, nil, 2]).answer           # => 3
Bar.call([]).message                   # => "no params"
```

The [order import](02-organizers.md#import-an-order-line) uses `Result` and `Option` in a complete
workflow.

### Sequencing (do-notation) – in_sequence

When a pipeline needs the intermediate values of earlier steps, chaining alone
gets awkward. `in_sequence` (ported from the [deterministic](https://github.com/pzol/deterministic)
gem, MIT License) gives you a do-notation style block: each step returns a
`Result`, the sequence short-circuits on the first `Failure`, and values bound
with `get`/`let` are available to all subsequent steps by name.

```ruby
class DownloadRemit
  include Switchyard::Prelude

  def call(row, log)
    in_sequence do
      get(:url)      { extract_url(row) }        # binds the Success value to :url
      get(:file)     { fetch(url) }              # :url is available here
      let(:name)     { File.basename(url) }      # binds a plain (non-Result) value
      and_then       { validate(file) }          # step without binding
      observe        { log << "got #{name}" }    # side effect, return value ignored
      and_yield      { Success(name) }           # final result of the sequence
    end
  end

  def extract_url(row)
    row.key?(:url) ? Success(row[:url]) : Failure("no url")
  end

  def fetch(url)
    Success("content of #{url}")
  end

  def validate(file)
    file.empty? ? Failure("empty file") : Success(file)
  end
end

log = []
DownloadRemit.new.call({ url: "https://example.com/remit.csv" }, log) # => Success("remit.csv")
DownloadRemit.new.call({}, log)                                       # => Failure("no url")
log                                                                   # => ["got remit.csv"]
```

* `get(:name) { ... }` – runs a step returning a `Result`; on `Success` binds the
  unwrapped value to `name`, on `Failure` stops the sequence and returns it.
* `let(:name) { ... }` – binds the block's plain return value (no `Result` involved).
* `and_then { ... }` – runs a step returning a `Result` without binding its value.
* `observe { ... }` – runs a side effect; its return value is ignored.
* `and_yield { ... }` – mandatory final step; its `Result` is the value of the
  whole `in_sequence` block.

The steps can call only the public methods of the class.

### Pattern matching

Now that you have some result, you want to control flow by providing patterns.
`#match` chooses the block by the variant, and by a condition on its value.

```ruby
Success(1).match do
  Success() { |s| "success #{s}" }
  Failure() { |f| "failure #{f}" }
end # => "success 1"
```

Note1: the variant's inner value(s) have been unwrapped, and passed to the block.

Note2: only the __first__ matching pattern block will be executed, so order __can__ be important.

Note3: you can omit block parameters if you don't use them, or you can use `_` to signify that you don't care about their values. If you specify parameters, their number must match the number of values in the variant.

The result returned will be the value of the block that is executed.

Guards

```ruby
Success(1).match do
  Success(where { s == 1 }) { |s| "Success #{s}" }
  Success()                 { |s| "another #{s}" }
  Failure()                 { |f| "failure #{f}" }
end # => "Success 1"
```

Note1: the guard has access to variable names defined by the block arguments. If the block has no parameters, the guard uses the names declared by the variant: `s` for `Success` and `Some`, `f` for `Failure`.

Note2: the guard is not evaluated using the enclosing context's `self`; if you need to call methods on the enclosing scope, you must specify a receiver.

Note3: a value or a class goes in the guard. `Success(1) { ... }` raises an `ArgumentError`.

Also you can match the result class

```ruby
Success([1, 2, 3]).match do
  Success(where { s.is_a?(Array) }) { |s| s.first }
  Success()                         { |s| s }
  Failure()                         { |f| f }
end # => 1
```

Matches must be exhaustive, otherwise a `Switchyard::Enum::MatchError` will be raised, showing the variants which have not been covered.

```ruby
Success(1).match do
  Failure() { |f| "you'll never get me" }
end # => Switchyard::Enum::MatchError
```

You can also use the `case/in` of Ruby

```ruby
case Success(1)
in Switchyard::Result::Success[s] then "success #{s}"
in Switchyard::Result::Failure[f] then "failure #{f}"
end # => "success 1"
```

### Option

```ruby
Some(1).some?                          # => true
Some(1).none?                          # => false
None.some?                             # => false
None.none?                             # => true
```

Maps an `Option` with the value `a` to the same `Option` with the value `b`.

```ruby
Some(1).fmap { |n| n + 1 }             # => Some(2)
None.fmap { |n| n + 1 }                # => None
```

Maps an `Option` with the value `a` to another `Option` with the value `b`.

```ruby
Some(1).map  { |n| Some(n + 1) }       # => Some(2)
Some(1).map  { |n| None }              # => None
None.map     { |n| Some(n + 1) }       # => None
```

Get the inner value or provide a default for a `None`. Calling `#value` on a `None` will raise a `NoMethodError`

```ruby
Some(1).value                          # => 1
Some(1).value_or(2)                    # => 1
None.value                             # => NoMethodError
None.value_or(0)                       # => 0
```

Add the inner values of two options. The result is `None` if one of them is missing.

```ruby
Some(1).map { |a| Some(2).fmap { |b| a + b } } # => Some(3)
Some(1).map { |a| None.fmap { |b| a + b } }    # => None
```

### Coercion

```ruby
Option.any?(nil)                       # => None
Option.any?([])                        # => None
Option.any?({})                        # => None
Option.any?(1)                         # => Some(1)

Option.some?(nil)                      # => None
Option.some?([])                       # => Some([])
Option.some?({})                       # => Some({})
Option.some?(1)                        # => Some(1)

Option.try! { Some(1) }                # => Some(1)
Option.try! { raise "error" }          # => None

Some(1).match {
  Some(where { s == 1 }) { |s| s + 1 }
  Some()                 { |s| 1 }
  None()                 { 0 }
}                                      # => 2
```

Use `Option.some?` for a value that can be `nil`. If the next value can be `nil` too, use `map` and
wrap it again: `fmap` raises an `ArgumentError` when its block returns `nil`.

```ruby
User = Struct.new(:name)

name_of = ->(user) { Option.some?(user).map { |u| Option.some?(u.name) }.value_or("anonymous") }

name_of.call(User.new("Ada"))          # => "Ada"
name_of.call(User.new(nil))            # => "anonymous"
name_of.call(nil)                      # => "anonymous"
```

### Enums (custom ADTs)

All the above are implemented using enums, see their definition, for more details.

```ruby
Threenum = Switchyard::enum {
            Nullary()
            Unary(:a)
            Binary(:a, :b)
           }

Threenum.variants.sort                 # => [:Binary, :Nullary, :Unary]
```

Initialize

```ruby
n = Threenum.Nullary                   # => Nullary
n.value                                # => NoMethodError

u = Threenum.Unary(1)                  # => Unary(1)
u.value                                # => 1

b = Threenum::Binary(2, 3)             # => Binary(a: 2, b: 3)
b.value                                # => {a: 2, b: 3}
```

Pattern matching

```ruby
Threenum::Unary(5).match {
  Nullary() {        0 }
  Unary()   { |u|    u }
  Binary()  { |a, b| a + b }
}                                      # => 5

# or
t = Threenum::Unary(5)
Threenum.match(t) {
  Nullary() {        0 }
  Unary()   { |u|    u }
  Binary()  { |a, b| a + b }
}                                      # => 5
```

If you want to return the whole matched object, use `self`: it refers to the scope enclosing the `match` call. Here it is the list on which `drop` is called.

```ruby
List = Switchyard::enum {
  Cons(:head, :tail)
  Nil()
}

Switchyard::impl(List) {
  def drop(n)
    match {
      Cons(where { n > 0 }) { |h, t| t.drop(n - 1) }
      Cons()                { self }
      Nil()                 { raise IndexError, "empty list" }
    }
  end
}

List.Cons(1, List.Cons(2, List.Nil)).drop(1) # => Cons(head: 2, tail: Nil)
List.Nil.drop(1)                             # => IndexError
```

With guard clauses

```ruby
Threenum::Unary(5).match {
  Nullary() {     0 }
  Unary()   { |u| u }
  Binary(where { a.is_a?(Integer) && b.is_a?(Integer) }) { |a, b| a + b }
  Binary()  { |a, b| raise "Expected a, b to be numbers" }
}                                      # => 5
```

#### Add methods with impl

```ruby
Switchyard::impl(Threenum) {
  def sum
    match {
      Nullary() {        0 }
      Unary()   { |u|    u }
      Binary()  { |a, b| a + b }
    }
  end

  def +(other)
    match {
      Nullary() {        other.sum }
      Unary()   { |a|    self.sum + other.sum }
      Binary()  { |a, b| self.sum + other.sum }
    }
  end
}

Threenum.Nullary + Threenum.Unary(1)   # => 1
```

All matches must be exhaustive; otherwise a `Switchyard::Enum::MatchError` is raised.
