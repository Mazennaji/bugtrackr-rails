require "rails_helper"

RSpec.describe PrimaryKeyAuditor do
  it "audits primary keys across database tables" do
    res = described_class.new.call
    expect(res[:table_count]).to be > 0
    expect(res[:with_pk_count]).to be > 0
    expect(res[:entries].first).to include(:table, :primary_key, :has_pk)
  end
end
