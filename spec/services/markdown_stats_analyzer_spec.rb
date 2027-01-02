require "rails_helper"

RSpec.describe MarkdownStatsAnalyzer do
  it "counts headings, list items, code fences, and links" do
    md = <<~MD
      # Title
      ## Subtitle
      - Item 1
      * Item 2
      ```ruby
      puts "hi"
      ```
      [Docs](https://example.com)
    MD
    res = described_class.new(markdown: md).call
    expect(res[:lines]).to eq(8)
    expect(res[:headings]).to eq(2)
    expect(res[:list_items]).to eq(2)
    expect(res[:code_fences]).to eq(1)
    expect(res[:links]).to eq(1)
  end
end
