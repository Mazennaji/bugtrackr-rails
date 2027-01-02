require "rails_helper"

RSpec.describe YamlSyntaxValidator do
  it "validates valid YAML and extracts top-level keys" do
    res = described_class.new(raw_yaml: "service: bugtrackr\nport: 3000\n").call
    expect(res[:valid]).to be(true)
    expect(res[:top_key_count]).to eq(2)
    expect(res[:top_keys]).to eq(%w[service port])
  end

  it "returns syntax error details for invalid YAML" do
    res = described_class.new(raw_yaml: "key: [unclosed").call
    expect(res[:valid]).to be(false)
    expect(res[:error]).not_to be_empty
  end
end
