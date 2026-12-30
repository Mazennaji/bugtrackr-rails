require "rails_helper"

RSpec.describe QueryExplainInspector do
  it "runs EXPLAIN on safe preset queries" do
    result = described_class.new(preset: "issues_by_priority").call
    expect(result[:preset]).to eq("issues_by_priority")
    expect(result[:sql]).to include("SELECT")
    expect(result[:plan]).to be_present
  end
end
