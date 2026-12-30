require "rails_helper"

RSpec.describe UuidVersionInspector do
  it "validates UUID format and reports version and variant" do
    result = described_class.new(uuid: "550E8400-E29B-41D4-A716-446655440000").call
    expect(result[:valid]).to be(true)
    expect(result[:version]).to eq("v4")
    expect(result[:variant]).to eq("RFC 4122")
    expect(result[:canonical]).to eq("550e8400-e29b-41d4-a716-446655440000")
  end
end
