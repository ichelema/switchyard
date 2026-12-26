# Testing

Start with the organizer's public interface. Check both the values it returns
and the work it should skip on failure. For an isolated action, pass a hash
to `execute`. Use `ContextFactory` when earlier steps produce input that's
hard to reproduce by hand.

## Test the workflow and one action

Save the [usage example](../README.md#usage) as `welcome.rb` and keep the
three class definitions and the `require` line. Leave out the loop that prints
the results. With RSpec installed, save the following as `welcome_spec.rb`
in the same directory:

```ruby
require_relative "welcome"
require "switchyard/testing"

RSpec.describe Welcome do
  it "greets the user by their trimmed name" do
    result = Welcome.call(name: " Ada ")
    expect(result).to be_success
    expect(result.greeting).to eq("Hello, Ada!")
  end

  it "does not produce a greeting for a blank name" do
    result = Welcome.call(name: "  ")
    expect(result).to be_failure
    expect(result.message).to eq("Name is required")
    expect(result).not_to have_key(:greeting)
  end
end

RSpec.describe Greet do
  it "accepts a prepared input directly" do
    expect(Greet.execute(clean_name: "Ada").greeting).to eq("Hello, Ada!")
  end

  it "uses the output of NormalizeName" do
    context = Switchyard::Testing::ContextFactory
      .make_from(Welcome)
      .for(Greet)
      .with(name: " Ada ")

    expect(context.clean_name).to eq("Ada")
    expect(context).not_to have_key(:greeting)
    expect(Greet.execute(context).greeting).to eq("Hello, Ada!")
  end
end
```

```bash
rspec welcome_spec.rb
```

## How ContextFactory works

`make_from` selects the organizer. `for` selects the action to stop before.
`with` forwards its arguments to the organizer's `call` method. The factory
runs the preceding steps and returns the context just before the selected
action's block. You then run that action yourself.

This is real execution, not a fixture generator. Stub external services used
by earlier actions. If an earlier action stops the workflow, the target might
never run. Check the inputs before testing the target. If the organizer does
extra work in `call`, use a test-only organizer or a wrapper like the one in
the [ContextFactory specs](../spec/acceptance/testing/context_factory_spec.rb).

## Test an import without writing to the order

Save the [four actions and organizer](organizers.md#import-an-order-line) in
`import_line.rb`. Put this spec beside it as `import_line_spec.rb`. The first
example checks what reaches the final action before it changes the array.
The second checks the whole workflow: a missing price must leave an existing
order intact.

```ruby
require_relative "import_line"
require "switchyard/testing"

RSpec.describe ImportLine do
  let(:catalog) { { "TEA" => 350 } }
  let(:lines) { [{ sku: "CAKE", quantity: 1, cents: 200 }] }

  it "prepares a priced line without appending it" do
    context = Switchyard::Testing::ContextFactory
      .make_from(described_class)
      .for(AppendLine)
      .with(row: { sku: " tea ", quantity: "2" }, catalog:, lines:)

    expect(context).to be_success
    expect(context.values_at(:sku, :quantity, :unit_cents)).to eq(["TEA", 2, 350])
    expect(context).not_to have_key(:line_total)
    expect(lines.length).to eq(1)
  end

  it "leaves the order unchanged when the product is unknown" do
    result = described_class.call(row: { sku: "COFFEE", quantity: "1" }, catalog:, lines:)

    expect(lines).to eq([{ sku: "CAKE", quantity: 1, cents: 200 }])
    expect(result).to be_failure
    expect(result.message).to eq("Unknown product: COFFEE")
    expect(result).not_to have_key(:line_total)
  end
end
```

```bash
rspec import_line_spec.rb
```

To exercise the no-write guarantee, use the organizer rather than the factory
for the failure case. The factory would stop before the write even if the
workflow accidentally accepted an unknown product.

## Working on Switchyard

From a checkout of the gem, install the development dependencies and run the
project checks. The default Rake task runs RSpec and RuboCop.

```bash
bundle install
bundle exec rake
```

For tests alone, run:

```bash
bundle exec rspec spec
```

To generate the API reference locally, run the YARD task and open
`doc/index.html`. The generated reference is separate from these guides.

```bash
bundle exec rake yard
```
