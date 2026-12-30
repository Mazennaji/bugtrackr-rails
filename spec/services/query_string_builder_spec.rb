require "rails_helper"

RSpec.describe QueryStringBuilder do
  it "builds a URL-encoded query string and full URL" do
    result = described_class.new(base_url: "https://api.example.com/issues", pairs_text: "status=open\nq=auth bug").call
    expect(result[:count]).to eq(2)
    expect(result[:full_url]).to eq("https://api.example.com/issues?status=open&q=auth+bug")
  end
end
