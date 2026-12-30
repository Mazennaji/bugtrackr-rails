require "rails_helper"

RSpec.describe LogSeverityAnalyzer do
  it "counts log lines by severity level" do
    result = described_class.new(logs: "INFO started\nERROR failed\nWARN slow\nERROR timeout").call
    expect(result[:total_lines]).to eq(4)
    expect(result[:counts]["ERROR"]).to eq(2)
    expect(result[:counts]["WARN"]).to eq(1)
    expect(result[:counts]["INFO"]).to eq(1)
  end
end
