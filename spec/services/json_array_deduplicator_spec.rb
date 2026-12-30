require "rails_helper"

RSpec.describe JsonArrayDeduplicator do
  it "deduplicates JSON array items and reports removed count" do
    result = described_class.new(raw_json: '["a","b","a","c"]').call
    expect(result[:valid]).to be(true)
    expect(result[:original_count]).to eq(4)
    expect(result[:unique_count]).to eq(3)
    expect(result[:removed_count]).to eq(1)
  end
end
