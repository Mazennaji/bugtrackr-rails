require "rails_helper"

RSpec.describe DbIndexAuditor do
  it "audits foreign key columns for database index coverage" do
    result = described_class.new.call
    expect(result[:total_fk_columns]).to be > 0
    expect(result[:findings]).to be_an(Array)
  end
end
