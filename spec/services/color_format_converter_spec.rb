require "rails_helper"

RSpec.describe ColorFormatConverter do
  it "converts 6-digit hex colors into RGB and HSL" do
    result = described_class.new(hex: "#ef4444").call
    expect(result[:valid]).to be(true)
    expect(result[:rgb]).to eq("rgb(239, 68, 68)")
    expect(result[:hsl]).to start_with("hsl(")
  end
end
