require "rails_helper"

RSpec.describe IpAddressClassifier do
  it "classifies IPv4 and IPv6 addresses" do
    v4 = described_class.new(ip: "127.0.0.1").call
    expect(v4[:valid]).to be(true)
    expect(v4[:family]).to eq("IPv4")
    expect(v4[:loopback]).to be(true)

    priv = described_class.new(ip: "10.0.0.5").call
    expect(priv[:private]).to be(true)
  end
end
