require 'spec_helper'
require 'test_doubles'

describe ":expects macro using defaults" do
  context "when all expected keys are supplied" do
    it "is expected to ignore default values" do
      outcome = TestDoubles::AddsNumbersWithOptionalDefaults.execute(
        :first_number => 3,
        :second_number => 5,
        :third_number => 7
      )

      expect(outcome.total).to eq 15
    end
  end

  context "when defaults are supplied" do
    it "is expected to use static values" do
      outcome = TestDoubles::AddsNumbersWithOptionalDefaults.execute(
        :first_number => 3,
        :second_number => 7
      )

      expect(outcome.total).to eq 20
    end

    it "is expected to use dynamic values" do
      outcome = TestDoubles::AddsNumbersWithOptionalDefaults.execute(
        :first_number => 3,
        :third_number => 5
      )

      expect(outcome.total).to eq 18
    end

    it "is expected to process defaults in their defined order" do
      outcome = TestDoubles::AddsNumbersWithOptionalDefaults.execute(
        :third_number => 5,
        :first_number => 3
      )

      expect(outcome.total).to eq 18
    end

    it "is expected to use all defaults if required" do
      outcome = TestDoubles::AddsNumbersWithOptionalDefaults.execute(
        :first_number => 3
      )

      expect(outcome.total).to eq 23
    end
  end

  context "when used within an organizer" do
    it "is expected to process required defaults" do
      outcome = TestDoubles::OrganizerWithActionsUsingDefaults.call

      expect(outcome.total).to eq 20
    end
  end

  context "when the expected key is satisfied through an alias" do
    it "is expected to not apply the default" do
      action = Class.new do
        extend Switchyard::Action

        expects  :greeting, :default => "hello"
        promises :greeted

        executed do |ctx|
          ctx.greeted = ctx.greeting
        end
      end

      organizer = Class.new do
        extend Switchyard::Organizer

        aliases :salutation => :greeting
      end

      outcome = organizer.with(:salutation => "ciao").reduce([action])

      expect(outcome.greeted).to eq "ciao"
    end
  end

  context "when defaults are misconfigured" do
    it "is expected to raise an exception" do
      expect do
        # Needs to be specified in the block
        # as error is raised at define time
        class AddsNumbersWithIncorrectDefaults
          extend Switchyard::Action

          expects  :first,  :default => 10 # This one is fine. Other two arent
          expects  :second, :defalut => ->(ctx) { ctx[:first] + 7 }
          expects  :third,  :deafult => 10
          promises :total

          executed do |ctx|
            ctx.total = ctx.first + ctx.second + ctx.third
          end
        end
      end.to raise_error(Switchyard::UnusableExpectKeyDefaultError)
    end

    def define_action(*args)
      Class.new do
        extend Switchyard::Action

        expects(*args)
      end
    end

    it "is expected to name the unknown option of a single key" do
      expect { define_action(:first, :foo => 1) }.to raise_error(
        Switchyard::UnusableExpectKeyDefaultError, /You have foo\./
      )
    end

    it "is expected to name the unknown option of several keys" do
      expect { define_action(:first, :second, :foo => 1) }.to raise_error(
        Switchyard::UnusableExpectKeyDefaultError, /You have foo\./
      )
    end

    it "is expected to name the unknown option next to a default" do
      expect { define_action(:first, :default => 1, :foo => 2) }.to raise_error(
        Switchyard::UnusableExpectKeyDefaultError, /You have foo\./
      )
    end

    it "is expected to reject a default for several keys" do
      expect { define_action(:first, :second, :default => 1) }.to raise_error(
        Switchyard::UnusableExpectKeyDefaultError,
        /exactly one key, but `expects` received \[:first, :second\]/
      )
    end

    it "is expected to reject a default without a key" do
      expect { define_action(:default => 1) }.to raise_error(
        Switchyard::UnusableExpectKeyDefaultError,
        /exactly one key, but `expects` received \[\]/
      )
    end

    it "is expected to accept keys without options and one key with a default" do
      expect(define_action(:first).expected_keys).to eq [:first]
      expect(define_action(:first, :second).expected_keys).to eq %i[first second]
      expect(define_action(:first, :default => 1).expected_keys).to eq [:first]
    end
  end
end
