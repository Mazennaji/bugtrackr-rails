require "rails_helper"

RSpec.describe QuarterBoundsCalculator do
  it "computes bounds and business days for a valid quarter" do
    res = described_class.new(quarter_str: "2027-Q1").call
    expect(res[:valid]).to be(true)
    expect(res[:start_date]).to eq("2027-01-01")
    expect(res[:end_date]).to eq("2027-03-31")
    expect(res[:total_days]).to eq(90)
    expect(res[:business_days]).to eq(64)
  end

  it "returns an error for an invalid quarter string" do
    res = described_class.new(quarter_str: "2027-Q5").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).to include("YYYY-Q1..Q4")
  end
end
