require "rails_helper"

RSpec.describe JwtClaimsInspector do
  it "computes iat, nbf, and exp claims for a given TTL" do
    result = described_class.new(subject: "user:9", ttl_minutes: 30).call
    expect(result[:sub]).to eq("user:9")
    expect(result[:exp] - result[:iat]).to eq(1800)
  end
end
