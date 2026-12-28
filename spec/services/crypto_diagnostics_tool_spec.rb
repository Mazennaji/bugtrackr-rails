require "rails_helper"

RSpec.describe CryptoDiagnosticsTool do
  it "returns OpenSSL version, BCrypt cost, and fresh random secrets" do
    result = described_class.new.call
    expect(result[:openssl_version]).to be_present
    expect(result[:bcrypt_cost]).to be >= 4
    expect(result[:sample_hex_secret].length).to eq(64)
    expect(result[:sample_urlsafe_token]).to be_present
  end
end
