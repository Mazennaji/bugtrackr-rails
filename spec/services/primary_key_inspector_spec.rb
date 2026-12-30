require "rails_helper"

RSpec.describe PrimaryKeyInspector do
  it "lists primary keys and SQL types for database tables" do
    result = described_class.new.call
    expect(result[:table_count]).to be > 5
    issues = result[:entries].find { |e| e[:table] == "issues" }
    expect(issues[:primary_key]).to eq("id")
  end
end
