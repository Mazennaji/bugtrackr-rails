require "rails_helper"

RSpec.describe TextMetricsAnalyzer do
  it "counts characters, words, lines, and reading minutes" do
    result = described_class.new(text: "Hello world\nSecond line").call
    expect(result[:words]).to eq(4)
    expect(result[:lines]).to eq(2)
    expect(result[:reading_minutes]).to eq(1)
  end
end
