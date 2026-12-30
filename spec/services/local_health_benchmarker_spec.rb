require "rails_helper"

RSpec.describe LocalHealthBenchmarker do
  it "measures read-only health probe latencies in milliseconds" do
    result = described_class.new.call
    expect(result[:probes].size).to eq(4)
    expect(result[:total_ms]).to be >= 0
  end
end
