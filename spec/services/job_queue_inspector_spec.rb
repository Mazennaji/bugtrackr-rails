require "rails_helper"

RSpec.describe JobQueueInspector do
  it "returns queue adapter and job status metrics" do
    result = described_class.new.call
    expect(result[:adapter]).to be_present
    expect(result).to have_key(:pending)
  end
end
