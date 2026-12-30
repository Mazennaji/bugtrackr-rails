require "rails_helper"

RSpec.describe JsonSchemaInferrer do
  it "infers Draft-07 JSON Schema properties from a JSON object" do
    result = described_class.new(raw_json: '{"id":1,"title":"Bug","urgent":true}').call
    expect(result[:valid]).to be(true)
    expect(result[:property_count]).to eq(3)
    expect(result[:schema]).to include('"type": "integer"')
    expect(result[:schema]).to include('"type": "boolean"')
  end
end
