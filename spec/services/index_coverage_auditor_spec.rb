require "rails_helper"

RSpec.describe IndexCoverageAuditor do
  it "audits database indexes across tables" do
    res = described_class.new.call
    expect(res[:table_count]).to be > 0
    expect(res[:total_indexes]).to be > 0
    expect(res[:entries].first).to include(:table, :index_count, :unique_count, :names)
  end
end
