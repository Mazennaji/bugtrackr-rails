require "rails_helper"

RSpec.describe BusinessHoursEstimator do
  it "skips weekends when computing target SLA date" do
    friday = Date.new(2026, 12, 25)
    result = described_class.new(sla_hours: 16, start_date: friday).call
    expect(result[:business_days]).to eq(2)
    expect(result[:target_date]).to eq("2026-12-29")
  end
end
