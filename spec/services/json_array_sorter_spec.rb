require "rails_helper"

RSpec.describe JsonArraySorter do
  it "sorts JSON arrays ascending or descending" do
    asc = described_class.new(raw_json: '["c","a","b"]', descending: false).call
    expect(asc[:valid]).to be(true)
    expect(JSON.parse(asc[:output])).to eq(%w[a b c])

    desc = described_class.new(raw_json: '["c","a","b"]', descending: true).call
    expect(JSON.parse(desc[:output])).to eq(%w[c b a])
  end
end
