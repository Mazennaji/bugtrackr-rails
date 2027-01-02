require "rails_helper"

RSpec.describe HashDigestGenerator do
  it "computes SHA-256, SHA-512, and MD5 digests" do
    res = described_class.new(text: "bugtrackr").call
    expect(res[:length]).to eq(9)
    expect(res[:sha256].length).to eq(64)
    expect(res[:sha512].length).to eq(128)
    expect(res[:md5].length).to eq(32)
  end
end
