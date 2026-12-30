require "rails_helper"

RSpec.describe DbIndexListInspector do
  it "lists database indexes and unique index counts" do
    result = described_class.new.call
    expect(result[:total_indexes]).to be > 0
    expect(result[:indexes]).to be_an(Array)
  end
end
