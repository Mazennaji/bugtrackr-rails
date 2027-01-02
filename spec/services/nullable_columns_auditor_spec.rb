require "rails_helper"

RSpec.describe NullableColumnsAuditor do
  it "lists nullable columns across database tables" do
    result = described_class.new.call
    expect(result[:nullable_count]).to be > 0
    expect(result[:findings]).to be_an(Array)
  end
end
