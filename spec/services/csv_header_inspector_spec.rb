require "rails_helper"

RSpec.describe CsvHeaderInspector do
  it "inspects CSV headers and detects duplicates" do
    res = described_class.new(csv_text: "id,title,id\n1,Bug,1\n").call
    expect(res[:valid]).to be(true)
    expect(res[:column_count]).to eq(3)
    expect(res[:row_count]).to eq(2)
    expect(res[:duplicate_headers]).to eq([ "id" ])
  end

  it "returns an error for empty CSV input" do
    res = described_class.new(csv_text: "").call
    expect(res[:valid]).to be(false)
  end
end
