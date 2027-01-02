require "rails_helper"

RSpec.describe SchemaVersionChecker do
  it "returns applied migration count and latest schema version" do
    res = described_class.new.call
    expect(res[:migration_count]).to be > 0
    expect(res[:latest_version]).not_to eq("none")
    expect(res[:table_count]).to be > 0
    expect(res[:recent_versions]).not_to be_empty
  end
end
