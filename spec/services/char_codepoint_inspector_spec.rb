require "rails_helper"

RSpec.describe CharCodepointInspector do
  it "inspects character count, byte size, and Unicode codepoints" do
    result = described_class.new(text: "A!").call
    expect(result[:length]).to eq(2)
    expect(result[:ascii_only]).to be(true)
    expect(result[:characters].first[:codepoint]).to eq("U+0041")
  end
end
