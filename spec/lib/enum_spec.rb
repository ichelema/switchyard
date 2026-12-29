require 'spec_helper'

describe Switchyard::Enum do
  include Switchyard

  it "can't use value" do
    expect do
      InvalidEnum = Switchyard.enum do
        Unary(:value)
      end
    end.to raise_error ArgumentError
  end

  context "Nullary, Unary, Binary" do
    MyEnym = Switchyard.enum do
      Nullary()
      Unary(:a)
      Binary(:a, :b)
    end

    it "can't instantiate parent" do
      expect { MyEnym.new }.to \
        raise_error NoMethodError, /private method [`']new'/
    end

    it "Nullary" do
      n = MyEnym.Nullary

      expect(n).to be_a MyEnym
      expect(n).to be_a MyEnym::Nullary
      expect(n.name).to eq "Nullary"
      expect { n.value }.to raise_error NoMethodError
      expect(n.inspect).to eq "Nullary"
      expect(n.to_s).to eq ""
      # rubocop:disable-next Lint/EmptyBlock
      expect(n.fmap {}).to eq n
    end

    it "Unary" do
      u = MyEnym::Unary(1)

      expect(u).to be_a MyEnym
      expect(u).to be_a MyEnym::Unary
      expect(u.name).to eq "Unary"
      expect(u.a).to eq 1
      expect(u.value).to eq 1
      expect(u.inspect).to eq "Unary(1)"
      expect(u.to_s).to eq "1"
    end

    it "Binary" do
      # hash
      b = MyEnym::Binary(:a => 1, :b => 2)
      expect(b).to be_a MyEnym
      expect(b).to be_a MyEnym::Binary
      expect(b.name).to eq "Binary"
      expect(b.inspect).to eq "Binary(a: 1, b: 2)"

      expect(b.a).to eq 1
      expect(b.b).to eq 2
      expect(b.value).to eq(:a => 1, :b => 2)

      # values only
      b = MyEnym::Binary(1, 2)
      expect(b.value).to eq(:a => 1, :b => 2)

      # other names are ok
      b = MyEnym::Binary(:c => 1, :d => 2)
      expect(b.value).to eq(:a => 1, :b => 2)

      expect { MyEnym::Binary(1) }.to raise_error ArgumentError
    end

    it "generated enum" do
      expect(MyEnym.variants.sort).to eq %i[Unary Binary Nullary].sort
      expect(MyEnym.constants.sort.inspect).to eq %i[Matcher Unary Binary Nullary].sort.to_s

      b = MyEnym::Binary(:a => 1, :b => 2)

      res =
        MyEnym.match(b) do
          Nullary() { 0 }
          Unary() { |a| a }
          Binary() { |x, y| [x, y] }
        end

      expect(res).to eq [1, 2]

      res =
        b.match do
          Nullary() { 0 }
          Unary() { |a| a }
          Binary() { |x, y| [x, y] }
        end

      expect(res).to eq [1, 2]

      expect do
        b.match do
          Nullary # Nullary is treated as a constant
        end
      end.to raise_error(NameError)

      expect do
        b.match do
          Nullary()
          Unary()
          Binary()
        end
      end.to raise_error ArgumentError, "No block given to `Nullary`"
    end
  end

  context "when a variant receives a value or a class instead of a guard" do
    [1, 2, nil, false, Integer, 1..3].each do |pattern|
      it "Result rejects `Success(#{pattern.inspect})`" do
        expect do
          Switchyard::Result.Success(2).match do
            Success(pattern) { |s| s }
            Success() { |s| s }
            Failure() { |f| f }
          end
        end.to raise_error(ArgumentError, /`Success\(#{Regexp.escape(pattern.inspect)}\)`.*where/)
      end
    end

    it "Option rejects it even when the value is another variant" do
      expect do
        Switchyard::Option.None.match do
          Some(1) { |s| s }
          None() { 0 }
        end
      end.to raise_error(ArgumentError, /`Some\(1\)`.*where/)
    end

    it "a custom enum rejects it and shows every argument" do
      expect do
        MyEnym.Binary(1, 2).match do
          Nullary() { 0 }
          Unary() { |a| a }
          Binary(1, 2) { |a, b| a + b }
        end
      end.to raise_error(ArgumentError, /`Binary\(1, 2\)`.*where/)
    end
  end

  context "when a guarded block has no parameters" do
    it "Result evaluates the guard" do
      outcomes = [1, 2].map do |number|
        Switchyard::Result.Success(number).match do
          Success(where { s == 1 }) { "one" }
          Success() { "other" }
          Failure() { "error" }
        end
      end

      expect(outcomes).to eq %w[one other]
    end

    it "Option evaluates the guard of Some and of None" do
      enabled = false
      outcomes = [Switchyard::Option.Some(1), Switchyard::Option.None].map do |option|
        option.match do
          Some(where { s > 1 }) { "many" }
          Some() { "one" }
          None(where { enabled }) { "enabled" }
          None() { "none" }
        end
      end

      expect(outcomes).to eq %w[one none]
    end

    it "a custom enum evaluates the guard with the declared names" do
      outcomes = [MyEnym.Binary(1, 1), MyEnym.Binary(1, 2), MyEnym.Unary(3)].map do |value|
        value.match do
          Nullary() { "nullary" }
          Unary(where { a == 3 }) { "three" }
          Unary() { "unary" }
          Binary(where { a == b }) { "equal" }
          Binary() { "different" }
        end
      end

      expect(outcomes).to eq %w[equal different three]
    end

    it "raises MatchError when no guard matches" do
      expect do
        Switchyard::Result.Success(2).match do
          Success(where { s == 1 }) { "one" }
          Failure() { "error" }
        end
      end.to raise_error(Switchyard::Enum::MatchError, /No match could be made/)
    end
  end

  it "accepts a block that ignores several values with `_`" do
    outcome = MyEnym.Binary(1, 2).match do
      Nullary() { 0 }
      Unary() { |_| 1 }
      Binary() { |_, _| 2 }
    end

    expect(outcome).to eq 2
  end
end
