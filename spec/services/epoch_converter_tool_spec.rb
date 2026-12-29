require "rails_helper"

RSpec.describe EpochConverterTool do
  it "converts Unix epoch seconds and ISO strings into structured formats" do
    from_epoch = described_class.new(input: "1700000000").call
    expect(from_epoch[:valid]).to be(true)
    expect(from_epoch[:epoch_seconds]).to eq(1_700_000_000)
    expect(from_epoch[:utc_iso8601]).to include("2023-11-14")

    bad = described_class.new(input: "not-a-date").call
    expect(bad[:valid]).to be(false)
  end
end
