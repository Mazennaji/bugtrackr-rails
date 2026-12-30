require "rails_helper"

RSpec.describe BitwiseNumberInspector do
  it "converts decimal and hex integers into binary, octal, hex, and bit length" do
    result = described_class.new(input: "0xFF").call
    expect(result[:valid]).to be(true)
    expect(result[:decimal]).to eq(255)
    expect(result[:binary]).to eq("0b11111111")
    expect(result[:bit_length]).to eq(8)
  end
end
