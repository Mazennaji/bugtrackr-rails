require "rails_helper"

RSpec.describe LeapYearChecker do
  it "identifies leap years and non-leap years" do
    res = described_class.new(year: "2028").call
    expect(res[:valid]).to be(true)
    expect(res[:leap_year]).to be(true)
    expect(res[:days_in_year]).to eq(366)
    expect(res[:next_leap_year]).to eq(2032)

    non_leap = described_class.new(year: "2027").call
    expect(non_leap[:leap_year]).to be(false)
    expect(non_leap[:days_in_year]).to eq(365)
    expect(non_leap[:next_leap_year]).to eq(2028)
  end

  it "returns an error for non-numeric years" do
    res = described_class.new(year: "abcd").call
    expect(res[:valid]).to be(false)
  end
end
