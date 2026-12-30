require "rails_helper"

RSpec.describe XmlPayloadValidator do
  it "validates well-formed XML and rejects malformed XML" do
    ok = described_class.new(xml_text: "<root><item>1</item></root>").call
    expect(ok[:valid]).to be(true)
    expect(ok[:root_name]).to eq("root")
    expect(ok[:element_count]).to eq(2)

    bad = described_class.new(xml_text: "<root><unclosed></root>").call
    expect(bad[:valid]).to be(false)
  end
end
