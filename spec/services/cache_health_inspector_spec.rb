require "rails_helper"

RSpec.describe CacheHealthInspector do
  it "measures cache store roundtrip and latency" do
    result = described_class.new.call
    expect(result[:cache_store]).to be_present
    expect(result[:roundtrip_ok]).to eq(result[:cache_store] != "ActiveSupport::Cache::NullStore")
  end
end
