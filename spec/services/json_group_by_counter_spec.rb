require "rails_helper"

RSpec.describe JsonGroupByCounter do
  it "groups JSON array items by key and counts occurrences" do
    result = described_class.new(raw_json: '[{"p":"high"},{"p":"low"},{"p":"high"}]', key: "p").call
    expect(result[:valid]).to be(true)
    expect(result[:counts]).to eq("high" => 2, "low" => 1)
  end
end
