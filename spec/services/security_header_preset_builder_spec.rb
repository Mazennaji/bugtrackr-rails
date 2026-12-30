require "rails_helper"

RSpec.describe SecurityHeaderPresetBuilder do
  it "generates security and CORS headers for the given origin" do
    result = described_class.new(origin: "https://tracker.example.com").call
    expect(result[:headers]["Access-Control-Allow-Origin"]).to eq("https://tracker.example.com")
    expect(result[:headers]["X-Frame-Options"]).to eq("DENY")
  end
end
