require "rails_helper"

RSpec.describe TableNamingAuditor do
  it "audits database tables for snake_case compliance" do
    res = described_class.new.call
    expect(res[:table_count]).to be > 0
    expect(res[:compliant_count]).to eq(res[:table_count])
    expect(res[:entries].first).to include(:table, :snake_case, :length)
  end
end
