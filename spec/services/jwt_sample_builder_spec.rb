require "rails_helper"

RSpec.describe JwtSampleBuilder do
  it "encodes a signed JWT token and Bearer header" do
    result = described_class.new(user_id: 42, ttl_minutes: 30).call
    expect(result[:token]).to be_present
    expect(result[:auth_header]).to start_with("Authorization: Bearer ")
    decoded = JsonWebToken.decode(result[:token])
    expect(decoded[:user_id]).to eq(42)
  end
end
