require "rails_helper"

RSpec.describe WordFrequencyAnalyzer do
  it "counts word frequencies in descending order" do
    res = described_class.new(text: "Bug bug fix API fix bug", limit: 5).call
    expect(res[:total_words]).to eq(6)
    expect(res[:unique_words]).to eq(3)
    expect(res[:top_words].first).to eq({ word: "bug", count: 3 })
  end
end
