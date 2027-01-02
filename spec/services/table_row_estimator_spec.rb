require "rails_helper"

RSpec.describe TableRowEstimator do
  it "counts rows across core application tables" do
    res = described_class.new.call
    expect(res[:table_count]).to eq(10)
    expect(res[:total_rows]).to be >= 0
    expect(res[:entries].first).to include(:table, :row_count)
  end
end
