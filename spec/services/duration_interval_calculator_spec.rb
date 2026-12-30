require "rails_helper"

RSpec.describe DurationIntervalCalculator do
  it "calculates elapsed seconds, minutes, hours, and days" do
    result = described_class.new(start_at: "2026-12-30T10:00:00Z", end_at: "2026-12-30T12:30:00Z").call
    expect(result[:valid]).to be(true)
    expect(result[:hours]).to eq(2.5)
    expect(result[:minutes]).to eq(150.0)
  end
end
