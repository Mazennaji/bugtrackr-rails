require "rails_helper"

RSpec.describe RateLimitCalculator do
  it "calculates RPS, RPM, and daily capacity from quota and window" do
    result = described_class.new(requests: 120, window_seconds: 60).call
    expect(result[:requests_per_second]).to eq(2.0)
    expect(result[:requests_per_minute]).to eq(120.0)
    expect(result[:daily_capacity]).to eq(172_800)
  end
end
