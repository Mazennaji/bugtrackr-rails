require "rails_helper"

RSpec.describe HashDigestTool do
  it "computes SHA-256, SHA-512, SHA-1, and MD5 digests" do
    result = described_class.new(input: "bugtrackr").call
    expect(result[:bytes]).to eq(9)
    expect(result[:sha256].length).to eq(64)
    expect(result[:sha512].length).to eq(128)
    expect(result[:md5].length).to eq(32)
  end
end
