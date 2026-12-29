require "rails_helper"

RSpec.describe UrlQueryInspector do
  it "parses URL components and decoded query parameters" do
    result = described_class.new(url: "https://api.example.com:8443/v1/issues?status=open&tag=bug#top").call
    expect(result[:valid]).to be(true)
    expect(result[:host]).to eq("api.example.com")
    expect(result[:port]).to eq(8443)
    expect(result[:params]).to eq("status" => "open", "tag" => "bug")
    expect(result[:fragment]).to eq("top")
  end
end
