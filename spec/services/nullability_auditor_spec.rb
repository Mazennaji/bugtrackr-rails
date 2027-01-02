require "rails_helper"

RSpec.describe NullabilityAuditor do
  it "audits NOT NULL and nullable columns across tables" do
    res = described_class.new.call
    expect(res[:table_count]).to be > 0
    expect(res[:total_columns]).to be > 0
    expect(res[:not_null_columns]).to be > 0
    expect(res[:entries].first).to include(:table, :total_columns, :not_null_columns, :nullable_columns)
  end
end
