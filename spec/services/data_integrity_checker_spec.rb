require "rails_helper"

RSpec.describe DataIntegrityChecker do
  it "runs integrity checks and reports healthy status" do
    result = described_class.new.call
    expect(result[:checks].size).to eq(4)
    expect(result[:healthy]).to be(true)
  end
end
