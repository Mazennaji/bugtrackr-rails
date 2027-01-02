require "rails_helper"

RSpec.describe TimestampColumnsAuditor do
  it "audits created_at and updated_at columns across database tables" do
    result = described_class.new.call
    expect(result[:table_count]).to be > 5
    expect(result[:fully_audited]).to be > 0
  end
end
