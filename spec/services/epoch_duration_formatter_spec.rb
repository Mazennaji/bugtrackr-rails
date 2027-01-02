require "rails_helper"

RSpec.describe EpochDurationFormatter do
  it "formats seconds into days, hours, minutes, and seconds" do
    res = described_class.new(seconds: "90061").call
    expect(res[:valid]).to be(true)
    expect(res[:formatted]).to eq("1d 1h 1m 1s")
    expect(res[:milliseconds]).to eq(90_061_000)
  end

  it "returns an error for negative or non-integer values" do
    res = described_class.new(seconds: "-5").call
    expect(res[:valid]).to be(false)
  end
end
