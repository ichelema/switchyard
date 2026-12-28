require 'spec_helper'

describe Switchyard::Configuration do
  let(:action) do
    Class.new do
      extend Switchyard::Action

      expects :user
      executed(&:user)
    end
  end
  let(:organizer) { Class.new { extend Switchyard::Organizer } }
  let(:reducer) { Switchyard::Organizer::WithReducerFactory.make(organizer) }

  around do |example|
    original_logger = described_class.logger
    example.run
    described_class.logger = original_logger
  end

  context "when the logger is nil" do
    before { described_class.logger = nil }

    it "reports a missing key with the error of the contract" do
      expect { action.execute({}) }.to raise_error(Switchyard::ExpectedKeysNotInContextError)
    end

    it "does not prepare the log" do
      expect(reducer).to be_instance_of(Switchyard::Organizer::WithReducer)
    end
  end

  context "when the application has not set a logger" do
    it "does not prepare the log, because nobody reads it" do
      expect(reducer).to be_instance_of(Switchyard::Organizer::WithReducer)
    end

    it "prepares the log of an organizer that has its own logger" do
      organizer.log_with Logger.new(StringIO.new)

      expect(reducer).to be_instance_of(Switchyard::Organizer::WithReducerLogDecorator)
    end
  end

  context "when the application has set a logger" do
    before { described_class.logger = Logger.new(StringIO.new) }

    it "prepares the log" do
      expect(reducer).to be_instance_of(Switchyard::Organizer::WithReducerLogDecorator)
    end
  end
end
