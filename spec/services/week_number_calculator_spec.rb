require "rails_helper"

RSpec.describe WeekNumberCalculator do
  it "computes ISO week number, ISO year, day of year, and quarter" do
    res = described_class.new(date_str: "2027-01-02").call
    expect(res[:valid]).to be(true)
    expect(res[:iso_week]).to eq(53)
    expect(res[:iso_year]).to eq(2026)
    expect(res[:day_of_year]).to eq(2)
    expect(res[:quarter]).to eq(1)
  end

  it "returns an error for invalid dates" do
    res = described_class.new(date_str: "2027-02-30").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).to include("YYYY-MM-DD")
  end
end
