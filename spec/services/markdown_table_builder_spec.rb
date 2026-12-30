require "rails_helper"

RSpec.describe MarkdownTableBuilder do
  it "converts comma-separated rows into a Markdown table" do
    result = described_class.new(csv_text: "Name,Role\nAda,Owner\nLinus,Dev").call
    expect(result[:valid]).to be(true)
    expect(result[:row_count]).to eq(2)
    expect(result[:markdown]).to include("| Name | Role |")
    expect(result[:markdown]).to include("| --- | --- |")
  end
end
