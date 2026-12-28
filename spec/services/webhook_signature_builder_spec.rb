require "rails_helper"

RSpec.describe WebhookSignatureBuilder do
  it "computes an HMAC-SHA256 signature header for a JSON payload" do
    result = described_class.new(payload: '{"event":"issue.created"}', secret: "topsecret").call
    expect(result[:algorithm]).to eq("HMAC-SHA256")
    expect(result[:signature_header]).to start_with("sha256=")
    expect(result[:digest].length).to eq(64)
  end
end
