require "rails_helper"

RSpec.describe CsvJsonConverter do
  it "converts CSV with headers into JSON rows" do
    result = described_class.new(csv_text: "id,title\n1,Login Bug\n2,API Timeout").call
    expect(result[:valid]).to be(true)
    expect(result[:row_count]).to eq(2)
    expect(result[:headers]).to eq(%w[id title])
    expect(result[:json]).to include("Login Bug")
  end
end
