require "rails_helper"

RSpec.describe UuidV4GeneratorTool do
  it "generates the requested number of RFC-4122 v4 UUIDs" do
    res = described_class.new(count: 3, uppercase: true).call
    expect(res[:count]).to eq(3)
    expect(res[:uuids].size).to eq(3)
    expect(res[:uuids].first).to match(/\A[0-9A-F]{8}-[0-9A-F]{4}-4[0-9A-F]{3}-[89AB][0-9A-F]{3}-[0-9A-F]{12}\z/)
  end
end
