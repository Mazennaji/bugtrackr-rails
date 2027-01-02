require "rails_helper"

RSpec.describe Base64CodecTool do
  it "encodes and decodes UTF-8 strings" do
    encoded = described_class.new(text: "bugtrackr-43", mode: "encode").call
    expect(encoded[:valid]).to be(true)
    expect(encoded[:output]).to eq("YnVndHJhY2tyLTQz")

    decoded = described_class.new(text: encoded[:output], mode: "decode").call
    expect(decoded[:valid]).to be(true)
    expect(decoded[:output]).to eq("bugtrackr-43")
  end

  it "returns an error for invalid base64 input" do
    res = described_class.new(text: "%%%not_base64%%%", mode: "decode").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).not_to be_empty
  end
end
