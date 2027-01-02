require "rails_helper"

RSpec.describe TimezoneOffsetChecker do
  it "computes offset and ISO timestamp for a valid time zone" do
    res = described_class.new(zone_name: "UTC").call
    expect(res[:valid]).to be(true)
    expect(res[:zone]).to eq("UTC")
    expect(res[:formatted_offset]).to eq("+00:00")
  end

  it "returns an error for an unknown time zone" do
    res = described_class.new(zone_name: "Mars/Olympus").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).to include("Unknown time zone")
  end
end
