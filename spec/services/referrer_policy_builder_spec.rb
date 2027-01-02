require "rails_helper"

RSpec.describe ReferrerPolicyBuilder do
  it "builds default strict-origin-when-cross-origin and restrictive permissions headers" do
    res = described_class.new.call
    expect(res[:policy]).to eq("strict-origin-when-cross-origin")
    expect(res[:referrer_header]).to eq("Referrer-Policy: strict-origin-when-cross-origin")
    expect(res[:permissions_header]).to eq("Permissions-Policy: camera=(), microphone=(), geolocation=()")
  end

  it "allows camera and microphone for self when enabled" do
    res = described_class.new(policy: "no-referrer", camera: true, microphone: true).call
    expect(res[:policy]).to eq("no-referrer")
    expect(res[:permissions_header]).to eq("Permissions-Policy: camera=(self), microphone=(self), geolocation=()")
  end

  it "falls back to default policy for unknown policy values" do
    res = described_class.new(policy: "invalid-policy").call
    expect(res[:policy]).to eq("strict-origin-when-cross-origin")
  end
end
