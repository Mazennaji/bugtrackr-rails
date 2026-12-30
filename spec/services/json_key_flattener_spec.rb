require "rails_helper"

RSpec.describe JsonKeyFlattener do
  it "flattens nested JSON objects and arrays into dot-notation paths" do
    result = described_class.new(raw_json: '{"user":{"name":"Ada"},"tags":["api"]}').call
    expect(result[:valid]).to be(true)
    expect(result[:entries]).to eq("user.name" => "Ada", "tags[0]" => "api")
  end
end
