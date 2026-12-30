require "rails_helper"

RSpec.describe MarkdownPreviewRenderer do
  it "renders headings, bold text, inline code, and escapes raw HTML" do
    result = described_class.new(markdown: "# Title\nHello **world** `code` <script>").call
    expect(result[:html]).to include("<h1>Title</h1>")
    expect(result[:html]).to include("<strong>world</strong>")
    expect(result[:html]).to include("<code>code</code>")
    expect(result[:html]).not_to include("<script>")
  end
end
