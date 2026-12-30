require "rails_helper"

RSpec.describe PolicyTokenGenerator do
  it "generates tokens matching the requested length and mode" do
    alnum = described_class.new(length: 20, mode: "alnum").call
    expect(alnum[:token].length).to eq(20)

    hex = described_class.new(length: 16, mode: "hex").call
    expect(hex[:token]).to match(/\A[0-9a-f]{16}\z/)
  end
end
