require "rails_helper"

RSpec.describe LineEndingNormalizer do
  it "counts CRLF and LF endings and normalizes to LF" do
    res = described_class.new(text: "a\r\nb\nc\r\n", target: "lf").call
    expect(res[:crlf_count]).to eq(2)
    expect(res[:lf_only_count]).to eq(1)
    expect(res[:normalized]).to eq("a\nb\nc\n")
  end

  it "normalizes to CRLF when requested" do
    res = described_class.new(text: "a\nb", target: "crlf").call
    expect(res[:normalized]).to eq("a\r\nb")
  end
end
