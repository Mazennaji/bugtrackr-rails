require "rails_helper"

RSpec.describe ForeignKeyAuditor do
  it "lists database foreign keys across tables" do
    res = described_class.new.call
    expect(res[:table_count]).to be > 0
    expect(res[:foreign_key_count]).to be > 0
    expect(res[:entries].first).to include(:from_table, :column, :to_table, :on_delete)
  end
end
