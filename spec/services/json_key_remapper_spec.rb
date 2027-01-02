require "rails_helper"

RSpec.describe JsonKeyRemapper do
  it "renames matching keys in a JSON object" do
    res = described_class.new(raw_json: '{"old_id": 42, "name": "Bug"}', from_key: "old_id", to_key: "issue_id").call
    expect(res[:valid]).to be(true)
    expect(JSON.parse(res[:output])).to eq({ "issue_id" => 42, "name" => "Bug" })
  end

  it "renames matching keys across an array of objects" do
    res = described_class.new(raw_json: '[{"a": 1}, {"a": 2}]', from_key: "a", to_key: "b").call
    expect(res[:valid]).to be(true)
    expect(JSON.parse(res[:output])).to eq([ { "b" => 1 }, { "b" => 2 } ])
  end

  it "returns an error for invalid JSON" do
    res = described_class.new(raw_json: "{bad", from_key: "a", to_key: "b").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).not_to be_empty
  end
end
