require "rails_helper"

RSpec.describe PrefixedIdBatchGenerator do
  it "generates prefixed random IDs" do
    result = described_class.new(prefix: "tsk", count: 4).call
    expect(result[:count]).to eq(4)
    expect(result[:ids].all? { |id| id.start_with?("tsk_") }).to be(true)
  end
end
