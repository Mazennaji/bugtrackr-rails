require "rails_helper"

RSpec.describe SchemaHealthInspector do
  it "inspects database tables, row counts, and indexes" do
    result = described_class.new.call
    expect(result[:total_tables]).to be > 10
    expect(result[:tables].map { |t| t[:name] }).to include("issues", "users")
  end
end
