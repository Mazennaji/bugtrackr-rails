require "rails_helper"

RSpec.describe HexColorConverter do
  it "converts a 6-digit hex color to rgb and luminance" do
    res = described_class.new(hex: "#3b82f6").call
    expect(res[:valid]).to be(true)
    expect(res[:rgb]).to eq("rgb(59, 130, 246)")
    expect(res[:luminance]).to be_between(0.0, 1.0)
  end

  it "returns an error for invalid hex colors" do
    res = described_class.new(hex: "xyz").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).to include("6-digit hex")
  end
end
