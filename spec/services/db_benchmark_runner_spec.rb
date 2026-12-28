require "rails_helper"

RSpec.describe DbBenchmarkRunner do
  it "returns read-only query timings and total_ms" do
    result = described_class.new.call
    expect(result[:timings]).to be_an(Array)
    expect(result[:timings].size).to eq(4)
    expect(result[:total_ms]).to be >= 0
  end
end
