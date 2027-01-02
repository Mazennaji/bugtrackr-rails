require "rails_helper"

RSpec.describe RegexTesterTool do
  it "matches a valid regex and extracts capture groups" do
    res = described_class.new(pattern: 'issue-(\d+)', text: "fix/issue-42").call
    expect(res[:valid]).to be(true)
    expect(res[:matched]).to be(true)
    expect(res[:full_match]).to eq("issue-42")
    expect(res[:captures]).to eq([ "42" ])
  end

  it "returns an error for invalid regular expressions" do
    res = described_class.new(pattern: "[unclosed", text: "abc").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).not_to be_empty
  end
end
