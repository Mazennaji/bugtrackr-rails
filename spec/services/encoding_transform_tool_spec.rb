require "rails_helper"

RSpec.describe EncodingTransformTool do
  it "encodes and decodes Base64 and URL-encoded strings" do
    encoded = described_class.new(input: "hello world").call
    expect(encoded[:base64_encoded]).to eq("aGVsbG8gd29ybGQ=")
    expect(encoded[:url_encoded]).to eq("hello+world")

    decoded = described_class.new(input: "aGVsbG8gd29ybGQ=").call
    expect(decoded[:base64_decoded]).to eq("hello world")
  end
end
