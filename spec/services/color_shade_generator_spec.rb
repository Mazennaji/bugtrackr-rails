require "rails_helper"

RSpec.describe ColorShadeGenerator do
  it "generates lighter tints and darker shades for a 6-digit hex color" do
    result = described_class.new(hex: "#ef4444").call
    expect(result[:valid]).to be(true)
    expect(result[:base]).to eq("#ef4444")
    expect(result[:tint_40]).to match(/\A#[0-9a-f]{6}\z/)
    expect(result[:shade_40]).to match(/\A#[0-9a-f]{6}\z/)
  end
end
