require "rails_helper"

RSpec.describe MigrationHistoryInspector do
  it "lists applied database migration versions" do
    result = described_class.new.call
    expect(result[:total_count]).to be > 0
    expect(result[:latest_version]).to be_present
    expect(result[:recent_versions]).to be_an(Array)
  end
end
