require "rails_helper"

RSpec.describe EnvSecretRedactor do
  it "masks sensitive .env values while preserving non-secret keys" do
    result = described_class.new(env_text: "APP_ENV=production\nJWT_SECRET=supersecret\nPORT=3000").call
    expect(result[:redacted_count]).to eq(1)
    expect(result[:output]).to include("JWT_SECRET=[REDACTED]")
    expect(result[:output]).to include("APP_ENV=production")
  end
end
