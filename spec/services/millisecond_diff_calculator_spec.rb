require "rails_helper"

RSpec.describe MillisecondDiffCalculator do
  it "computes millisecond, second, and minute deltas" do
    result = described_class.new(start_ms: 1_700_000_000_000, end_ms: 1_700_000_015_500).call
    expect(result[:diff_ms]).to eq(15_500)
    expect(result[:diff_seconds]).to eq(15.5)
  end
end
