require "rails_helper"

RSpec.describe KeyFingerprintFormatter do
  it "formats SHA-256 and MD5 colon fingerprints" do
    result = described_class.new(material: "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5").call
    expect(result[:sha256_fingerprint]).to start_with("SHA256:")
    expect(result[:md5_fingerprint]).to include(":")
  end
end
