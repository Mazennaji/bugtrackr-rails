require "rails_helper"

RSpec.describe SubnetCalculatorTool do
  it "calculates IPv4 CIDR network, broadcast, netmask, and usable hosts" do
    result = described_class.new(cidr: "10.0.0.0/24").call
    expect(result[:valid]).to be(true)
    expect(result[:network]).to eq("10.0.0.0")
    expect(result[:broadcast]).to eq("10.0.0.255")
    expect(result[:netmask]).to eq("255.255.255.0")
    expect(result[:usable_hosts]).to eq(254)
  end
end
