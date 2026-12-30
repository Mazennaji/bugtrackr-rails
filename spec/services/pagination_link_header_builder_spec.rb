require "rails_helper"

RSpec.describe PaginationLinkHeaderBuilder do
  it "generates RFC 8288 Link headers with first, last, prev, and next" do
    result = described_class.new(base_url: "https://api.example.com/issues", page: 2, total_pages: 5).call
    expect(result[:header]).to include('rel="first"')
    expect(result[:header]).to include('rel="prev"')
    expect(result[:header]).to include('rel="next"')
    expect(result[:header]).to include('rel="last"')
  end
end
