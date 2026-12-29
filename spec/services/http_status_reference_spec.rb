require "rails_helper"

RSpec.describe HttpStatusReference do
  it "returns all status codes or filters by query" do
    all = described_class.new.call
    expect(all[:count]).to be >= 10

    filtered = described_class.new(query: "422").call
    expect(filtered[:count]).to eq(1)
    expect(filtered[:codes].first[:name]).to eq("Unprocessable Content")
  end
end
