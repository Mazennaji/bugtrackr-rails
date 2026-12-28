require "rails_helper"

RSpec.describe RuntimeDiagnosticsInspector do
  it "returns runtime environment and adapter diagnostics" do
    result = described_class.new.call
    expect(result[:environment]).to eq("test")
    expect(result[:database_adapter]).to be_present
  end
end
