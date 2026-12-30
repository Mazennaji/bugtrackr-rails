require "rails_helper"

RSpec.describe CsvColumnProfiler do
  it "profiles CSV columns for non-empty and unique counts" do
    result = described_class.new(csv_text: "status,owner\ntodo,Ada\ntodo,Linus\ndone,").call
    expect(result[:valid]).to be(true)
    expect(result[:row_count]).to eq(3)
    expect(result[:profiles].first[:unique_count]).to eq(2)
    expect(result[:profiles].last[:non_empty]).to eq(2)
  end
end
