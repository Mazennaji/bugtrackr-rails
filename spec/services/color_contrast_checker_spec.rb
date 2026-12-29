require "rails_helper"

RSpec.describe ColorContrastChecker do
  it "computes WCAG contrast ratio and AA/AAA compliance" do
    result = described_class.new(fg: "#ffffff", bg: "#0f172a").call
    expect(result[:valid]).to be(true)
    expect(result[:ratio]).to be >= 15.0
    expect(result[:aa_normal]).to be(true)
    expect(result[:aaa_normal]).to be(true)
  end
end
