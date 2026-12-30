require "rails_helper"

RSpec.describe JsonCanonicalizer do
  it "recursively sorts JSON object keys alphabetically" do
    result = described_class.new(raw_json: '{"z":1,"a":{"d":4,"b":2}}').call
    expect(result[:valid]).to be(true)
    expect(result[:canonical].index('"a"')).to be < result[:canonical].index('"z"')
    expect(result[:canonical].index('"b"')).to be < result[:canonical].index('"d"')
  end
end
