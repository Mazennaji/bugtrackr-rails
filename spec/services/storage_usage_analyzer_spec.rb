require "rails_helper"

RSpec.describe StorageUsageAnalyzer do
  it "summarizes active storage blobs and total bytes" do
    result = described_class.new.call
    expect(result).to have_key(:total_blobs)
    expect(result).to have_key(:total_mb)
  end
end
