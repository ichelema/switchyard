require 'spec_helper'

describe Switchyard::Configuration do
  let(:action) do
    Class.new do
      extend Switchyard::Action

      expects :user
      executed(&:user)
    end
  end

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
  end
end
