require 'spec_helper'

describe "edge cases and error paths" do
  include Switchyard::Prelude::Result
  include Switchyard::Prelude::Option

  describe Switchyard::Context do
    it "#add_to_context merges values" do
      ctx = Switchyard::Context.make(:a => 1)
      ctx.add_to_context(:b => 2)

      expect(ctx[:b]).to eq(2)
    end
  end

  describe Switchyard::Context::KeyVerifier do
    it "the base verifier requires throw_error_predicate to be overridden" do
      ctx = Switchyard::Context.make
      verifier = described_class.new(ctx, nil)

      expect { verifier.throw_error_predicate([]) }.to raise_error(NotImplementedError)
    end
  end

  describe "removed Null, Maybe() and Object extension" do
    it "defines no global Null class" do
      expect(Object.const_defined?(:Null)).to be(false)
    end

    # Maybe was a private method of Object: respond_to? does not see it
    it "defines no global Maybe method" do
      expect(Object.private_method_defined?(:Maybe)).to be(false)
    end

    it "does not add null? and some? to every object" do
      expect(Object.method_defined?(:null?)).to be(false)
      expect(Object.method_defined?(:some?)).to be(false)
    end

    # maybe.rb was opt-in: the examples above pass even if the file is there.
    # A require would add the methods to Object for the whole suite
    it "ships neither null.rb nor maybe.rb" do
      functional = File.expand_path("../../lib/switchyard/functional", __dir__)

      expect(Dir.children(functional)).not_to include("null.rb", "maybe.rb")
    end
  end

  describe "enum error paths" do
    it "raises when a variant is defined twice" do
      expect do
        Switchyard.enum do
          Dup()
          Dup()
        end
      end.to raise_error(ArgumentError, /already defined/)
    end

    it "the enum builder responds to any variant name" do
      builder = Switchyard::EnumBuilder.new(Class.new)

      expect(builder.respond_to?(:AnyVariantName)).to be(true)
    end

    it "raises MatchError when the match is not exhaustive" do
      expect do
        Some(1).match do
          Some() { |s| s }
        end
      end.to raise_error(Switchyard::Enum::MatchError, /non-exhaustive/)
    end

    it "raises MatchError when the block arity does not match the variant" do
      expect do
        Some(1).match do
          Some() { |a, b| [a, b] }
          None() { nil }
        end
      end.to raise_error(Switchyard::Enum::MatchError, /must match/)
    end

    it "raises MatchError when no guard matches" do
      expect do
        Some(1).match do
          Some(where { s > 100 }) { |s| s }
          None() { nil }
        end
      end.to raise_error(Switchyard::Enum::MatchError, /No match could be made/)
    end

    it "rejects unnamed/rest block parameters" do
      # su Ruby 3.1 |*| appare come [[:rest]] (ramo "Unnamed param"),
      # da Ruby 3.2 come [[:rest, :*]] (ramo "Only :req & :opt")
      expect do
        Some(1).match do
          Some() { |*| nil }
          None() { nil }
        end
      end.to raise_error(ArgumentError, /Unnamed param|Only :req & :opt/)
    end

    it "rejects keyword block parameters" do
      expect do
        Some(1).match do
          Some() { |**opts| opts }
          None() { nil }
        end
      end.to raise_error(ArgumentError, /Only :req & :opt params allowed/)
    end

    it "None deconstructs to an empty hash and array" do
      none = Switchyard::Option::None.new

      expect(none.deconstruct).to eq([])
      expect(none.deconstruct_keys(nil)).to eq({})
    end
  end

  describe "Option minor APIs" do
    it "#value_to_a returns the raw value" do
      expect(Some(1).value_to_a).to eq(1)
      expect(Switchyard::Option::None.new.value_to_a).to be_nil
    end

    it "Prelude None() builds the shared None" do
      expect(None().none?).to be(true)
    end

    it "Prelude Option() returns the Option enum" do
      expect(Option()).to eq(Switchyard::Option)
    end
  end

  describe "Result minor APIs" do
    it "#+ raises NotMonadError for non-Result operands" do
      expect { Success(1) + "not a result" } # rubocop:disable Style/StringConcatenation
        .to raise_error(Switchyard::Monad::NotMonadError)
    end

    it "Prelude try! wraps exceptions in Failure" do
      result = try! { raise "boom" }

      expect(result).to be_failure
      expect(result.value).to be_a(RuntimeError)
    end
  end
end
