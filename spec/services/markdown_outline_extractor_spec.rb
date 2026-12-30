require "rails_helper"

RSpec.describe MarkdownOutlineExtractor do
  it "extracts headings and links from Markdown text" do
    result = described_class.new(markdown: "# Intro\nSee [Docs](https://example.com)\n## API").call
    expect(result[:heading_count]).to eq(2)
    expect(result[:link_count]).to eq(1)
    expect(result[:links].first[:url]).to eq("https://example.com")
  end
end
