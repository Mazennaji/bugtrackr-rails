require "rails_helper"

RSpec.describe TableSnapshotCollector do
  it "captures row counts across all database tables" do
    result = described_class.new.call
    expect(result[:table_count]).to be > 5
    expect(result[:counts]).to have_key("issues")
  end
end
