require "rails_helper"

RSpec.describe SemverCalculatorTool do
  it "computes patch, minor, major bumps and git tag" do
    result = described_class.new(version: "v1.4.2").call
    expect(result[:valid]).to be(true)
    expect(result[:next_patch]).to eq("1.4.3")
    expect(result[:next_minor]).to eq("1.5.0")
    expect(result[:next_major]).to eq("2.0.0")
    expect(result[:git_tag]).to eq("v1.4.2")
  end
end
