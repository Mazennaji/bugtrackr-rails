require "rails_helper"

RSpec.describe IdentifierGeneratorTool do
  it "generates requested counts of UUIDs, API keys, and hex tokens" do
    result = described_class.new(count: 3).call
    expect(result[:uuids].size).to eq(3)
    expect(result[:api_keys].first).to start_with("btk_live_")
    expect(result[:hex_tokens].size).to eq(3)
  end
end
