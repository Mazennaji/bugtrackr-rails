require "rails_helper"

RSpec.describe ColumnTypeAuditor do
  it "aggregates column types across database tables" do
    res = described_class.new.call
    expect(res[:total_columns]).to be > 0
    expect(res[:type_count]).to be > 0
    expect(res[:types].first).to include(:type, :count)
  end
end
