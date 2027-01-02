require "rails_helper"

RSpec.describe XContentTypeHeaderTool do
  it "builds default nosniff, DENY, and same-origin headers" do
    res = described_class.new.call
    expect(res[:headers]).to eq([
      "X-Content-Type-Options: nosniff",
      "X-Frame-Options: DENY",
      "Cross-Origin-Opener-Policy: same-origin"
    ])
  end

  it "accepts SAMEORIGIN and falls back on invalid values" do
    res = described_class.new(frame_option: "SAMEORIGIN", coop: "invalid").call
    expect(res[:frame_option]).to eq("SAMEORIGIN")
    expect(res[:coop]).to eq("same-origin")
  end
end
