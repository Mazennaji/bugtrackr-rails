require "rails_helper"

RSpec.describe OpenapiSpecSummarizer do
  it "summarizes swagger/v1/swagger.yaml paths and operations" do
    result = described_class.new.call
    expect(result).to include(:exists, :paths_count, :operations_count, :paths)
    expect(result[:paths]).to be_an(Array)
  end
end
