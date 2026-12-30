require "rails_helper"

RSpec.describe HmacMultiSigner do
  it "computes SHA256, SHA384, and SHA512 HMAC digests" do
    result = described_class.new(secret: "s3cr3t", message: "payload").call
    expect(result[:sha256].length).to eq(64)
    expect(result[:sha384].length).to eq(96)
    expect(result[:sha512].length).to eq(128)
  end
end
