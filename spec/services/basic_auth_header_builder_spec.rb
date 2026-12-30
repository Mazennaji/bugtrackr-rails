require "rails_helper"

RSpec.describe BasicAuthHeaderBuilder do
  it "encodes username and password into a Basic auth header" do
    result = described_class.new(username: "dev", password: "secret").call
    expect(result[:encoded]).to eq("ZGV2OnNlY3JldA==")
    expect(result[:header]).to eq("Authorization: Basic ZGV2OnNlY3JldA==")
  end
end
