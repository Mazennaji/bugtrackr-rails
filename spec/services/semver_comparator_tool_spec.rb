require "rails_helper"

RSpec.describe SemverComparatorTool do
  it "compares two semantic versions accurately" do
    res = described_class.new(version_a: "v2.1.0", version_b: "2.0.9").call
    expect(res[:valid]).to be(true)
    expect(res[:comparison]).to eq(1)
    expect(res[:relation]).to eq("newer_than")
  end

  it "returns an error for invalid semver strings" do
    res = described_class.new(version_a: "1.2", version_b: "1.2.3").call
    expect(res[:valid]).to be(false)
  end
end
