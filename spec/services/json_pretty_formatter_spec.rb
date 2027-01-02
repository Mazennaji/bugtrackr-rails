require "rails_helper"

RSpec.describe JsonPrettyFormatter do
  it "formats JSON with 4-space indentation" do
    res = described_class.new(raw_json: '{"a":1}', indent: 4).call
    expect(res[:valid]).to be(true)
    expect(res[:output]).to include('    "a": 1')
  end

  it "returns an error for invalid JSON" do
    res = described_class.new(raw_json: "{bad").call
    expect(res[:valid]).to be(false)
  end
end
