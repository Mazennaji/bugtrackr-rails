require "rails_helper"

RSpec.describe JsonCsvConverter do
  it "converts a JSON array of objects into CSV" do
    result = described_class.new(raw_json: '[{"id":1,"name":"Bug"},{"id":2,"name":"Task"}]').call
    expect(result[:valid]).to be(true)
    expect(result[:row_count]).to eq(2)
    expect(result[:csv]).to include("id,name\n1,Bug\n2,Task")
  end
end
