require "rails_helper"

RSpec.describe JsonDepthAnalyzer do
  it "computes max depth, key count, and array count for nested JSON" do
    res = described_class.new(raw_json: '{"a": {"b": [1, 2]}}').call
    expect(res[:valid]).to be(true)
    expect(res[:max_depth]).to eq(4)
    expect(res[:keys]).to eq(2)
    expect(res[:arrays]).to eq(1)
  end

  it "returns an error for invalid JSON" do
    res = described_class.new(raw_json: "{invalid").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).not_to be_empty
  end
end
