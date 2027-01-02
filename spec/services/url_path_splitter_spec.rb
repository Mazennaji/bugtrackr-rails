require "rails_helper"

RSpec.describe UrlPathSplitter do
  it "splits URL paths into segments, depth, and extension" do
    result = described_class.new(path: "/api/v1/metrics.prom?foo=1").call
    expect(result[:normalized_path]).to eq("/api/v1/metrics.prom")
    expect(result[:depth]).to eq(3)
    expect(result[:segments]).to eq(%w[api v1 metrics.prom])
    expect(result[:extension]).to eq(".prom")
  end
end
