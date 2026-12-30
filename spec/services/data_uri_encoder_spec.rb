require "rails_helper"

RSpec.describe DataUriEncoder do
  it "encodes content into a base64 data URI" do
    result = described_class.new(mime: "text/plain", content: "hello").call
    expect(result[:data_uri]).to eq("data:text/plain;base64,aGVsbG8=")
  end
end
