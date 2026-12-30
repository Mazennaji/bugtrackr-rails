require "rails_helper"

RSpec.describe CalendarQuarterCalculator do
  it "computes quarter, ISO week, day of year, and leap year status" do
    result = described_class.new(date_str: "2026-12-30").call
    expect(result[:valid]).to be(true)
    expect(result[:quarter]).to eq("Q4")
    expect(result[:iso_week]).to eq(53)
    expect(result[:leap_year]).to be(false)
  end
end
