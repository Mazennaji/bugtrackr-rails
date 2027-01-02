require "rails_helper"

RSpec.describe JsonMinifierTool do
  it "minifies pretty-printed JSON and reports byte savings" do
    pretty = "{\n  \"a\": 1,\n  \"b\": 2\n}"
    result = described_class.new(raw_json: pretty).call
    expect(result[:valid]).to be(true)
    expect(result[:minified]).to eq('{"a":1,"b":2}')
    expect(result[:saved_percent]).to be > 0
  end
end
