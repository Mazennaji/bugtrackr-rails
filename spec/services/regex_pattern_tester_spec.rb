require "rails_helper"

RSpec.describe RegexPatternTester do
  it "matches valid regex patterns and rejects invalid syntax" do
    ok = described_class.new(pattern: "BUG-\\d+", text: "Fixed BUG-101 and BUG-202").call
    expect(ok[:valid]).to be(true)
    expect(ok[:matched]).to be(true)
    expect(ok[:matches]).to eq(%w[BUG-101 BUG-202])

    bad = described_class.new(pattern: "[unclosed", text: "abc").call
    expect(bad[:valid]).to be(false)
    expect(bad[:error]).to be_present
  end
end
