require "rails_helper"

RSpec.describe RetryBackoffSimulator do
  it "simulates exponential backoff delays with a cap" do
    result = described_class.new(base_seconds: 5, attempts: 4, max_seconds: 30).call
    expect(result[:schedule].map { |s| s[:delay_seconds] }).to eq([ 5, 10, 20, 30 ])
    expect(result[:total_seconds]).to eq(65)
  end
end
