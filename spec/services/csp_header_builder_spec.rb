require "rails_helper"

RSpec.describe CspHeaderBuilder do
  it "builds a default Content-Security-Policy header" do
    res = described_class.new.call
    expect(res[:header]).to eq("Content-Security-Policy: default-src 'self'; script-src 'self'; img-src 'self'; frame-ancestors 'none'")
    expect(res[:directives].size).to eq(4)
  end

  it "accepts allowed source overrides and falls back on invalid values" do
    res = described_class.new(default_src: "https:", img_src: "bad-value").call
    expect(res[:header]).to include("default-src https:")
    expect(res[:header]).to include("img-src 'self'")
  end
end
