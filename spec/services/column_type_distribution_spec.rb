require "rails_helper"

RSpec.describe ColumnTypeDistribution do
  it "summarizes column type counts across database tables" do
    result = described_class.new.call
    expect(result[:total_columns]).to be > 10
    expect(result[:types]).to be_a(Hash)
  end
end
