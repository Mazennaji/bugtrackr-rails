require "rails_helper"

RSpec.describe DbTableStatsInspector do
  it "returns row and column counts for database tables" do
    result = described_class.new.call
    expect(result[:table_count]).to be > 5
    expect(result[:tables]).to be_an(Array)
    expect(result[:tables].any? { |t| t[:table] == "issues" }).to be(true)
  end
end
