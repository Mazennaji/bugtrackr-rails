require "rails_helper"

RSpec.describe SqlInListFormatter do
  it "formats numeric and quoted string SQL IN clauses" do
    nums = described_class.new(raw_items: "1, 2\n2, 3", quote_strings: false).call
    expect(nums[:clause]).to eq("IN (1, 2, 3)")

    strs = described_class.new(raw_items: "high,critical", quote_strings: true).call
    expect(strs[:clause]).to eq("IN ('high', 'critical')")
  end
end
