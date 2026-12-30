require "rails_helper"

RSpec.describe DbPoolInspector do
  it "returns live connection pool statistics" do
    result = described_class.new.call
    expect(result[:size]).to be >= 1
    expect(result).to include(:connections, :busy, :idle, :dead, :waiting)
  end
end
