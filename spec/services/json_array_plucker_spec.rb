require "rails_helper"

RSpec.describe JsonArrayPlucker do
  it "plucks a key from each object in a JSON array" do
    result = described_class.new(raw_json: '[{"id":1,"name":"A"},{"id":2,"name":"B"}]', key: "name").call
    expect(result[:valid]).to be(true)
    expect(result[:values]).to eq(%w[A B])
  end
end
