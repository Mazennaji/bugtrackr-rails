require "rails_helper"

RSpec.describe DsnUrlInspector do
  it "parses database connection URLs and masks passwords" do
    result = described_class.new(dsn: "postgres://admin:secret@db.internal:5432/bugtrackr").call
    expect(result[:valid]).to be(true)
    expect(result[:scheme]).to eq("postgres")
    expect(result[:host]).to eq("db.internal")
    expect(result[:port]).to eq(5432)
    expect(result[:database]).to eq("bugtrackr")
    expect(result[:password_masked]).to eq("[REDACTED]")
  end
end
