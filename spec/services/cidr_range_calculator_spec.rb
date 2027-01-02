require "rails_helper"

RSpec.describe CidrRangeCalculator do
  it "computes first IP, last IP, and address count for IPv4 CIDR" do
    res = described_class.new(cidr: "10.0.0.0/24").call
    expect(res[:valid]).to be(true)
    expect(res[:first_ip]).to eq("10.0.0.0")
    expect(res[:last_ip]).to eq("10.0.0.255")
    expect(res[:total_addresses]).to eq(256)
  end

  it "returns an error for invalid CIDR input" do
    res = described_class.new(cidr: "not-a-cidr").call
    expect(res[:valid]).to be(false)
  end
end
