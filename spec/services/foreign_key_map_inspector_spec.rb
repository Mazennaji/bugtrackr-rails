require "rails_helper"

RSpec.describe ForeignKeyMapInspector do
  it "lists foreign key constraints across database tables" do
    result = described_class.new.call
    expect(result[:total_foreign_keys]).to be > 0
    expect(result[:foreign_keys]).to be_an(Array)
  end
end
