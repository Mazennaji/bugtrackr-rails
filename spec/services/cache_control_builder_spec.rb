require "rails_helper"

RSpec.describe CacheControlBuilder do
  it "builds a Cache-Control header with visibility, max-age, and SWR" do
    result = described_class.new(visibility: "public", max_age: 600, swr: 120).call
    expect(result[:header]).to eq("Cache-Control: public, max-age=600, stale-while-revalidate=120")
  end
end
