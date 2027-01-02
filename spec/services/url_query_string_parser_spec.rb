require "rails_helper"

RSpec.describe UrlQueryStringParser do
  it "parses and sorts query parameters" do
    res = described_class.new(raw_query: "?z=2&a=hello+world").call
    expect(res[:valid]).to be(true)
    expect(res[:param_count]).to eq(2)
    expect(res[:pairs]).to eq([
      { key: "a", value: "hello world" },
      { key: "z", value: "2" }
    ])
    expect(res[:normalized]).to eq("a=hello+world&z=2")
  end

  it "returns an error for empty query strings" do
    res = described_class.new(raw_query: "").call
    expect(res[:valid]).to be(false)
  end
end
