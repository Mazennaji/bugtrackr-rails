require "rails_helper"

RSpec.describe MonthBoundsCalculator do
  it "computes start, end, total days, and business days for YYYY-MM" do
    res = described_class.new(month_str: "2027-01").call
    expect(res[:valid]).to be(true)
    expect(res[:start_date]).to eq("2027-01-01")
    expect(res[:end_date]).to eq("2027-01-31")
    expect(res[:total_days]).to eq(31)
    expect(res[:business_days]).to eq(21)
  end

  it "returns an error for invalid month dates" do
    res = described_class.new(month_str: "2027-13").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).to include("YYYY-MM")
  end
end
