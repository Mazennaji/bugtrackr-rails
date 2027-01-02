require "rails_helper"

RSpec.describe HttpCacheDirectiveBuilder do
  it "builds a public Cache-Control header with max-age and stale-while-revalidate" do
    res = described_class.new(mode: "public", max_age: 600, swr: 120).call
    expect(res[:header]).to eq("Cache-Control: public, max-age=600, stale-while-revalidate=120")
  end

  it "omits max-age when mode is no-store" do
    res = described_class.new(mode: "no-store", max_age: 600, swr: 120).call
    expect(res[:header]).to eq("Cache-Control: no-store")
  end
end
