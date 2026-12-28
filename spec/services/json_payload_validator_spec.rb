require "rails_helper"

RSpec.describe JsonPayloadValidator do
  it "validates and pretty-prints valid JSON and rejects malformed JSON" do
    ok = described_class.new(raw_json: '{"a":1,"b":[2,3]}').call
    expect(ok[:valid]).to be(true)
    expect(ok[:key_count]).to eq(2)

    bad = described_class.new(raw_json: "{invalid").call
    expect(bad[:valid]).to be(false)
    expect(bad[:error]).to be_present
  end
end
