require "rails_helper"

RSpec.describe WebhookSignatureTester do
  it "computes and verifies HMAC-SHA256 webhook signatures" do
    tester = described_class.new(secret: "topsecret", payload: '{"event":"issue.created"}')
    sig = tester.call[:signature]
    expect(sig).to start_with("sha256=")
    expect(tester.valid_signature?(sig)).to be(true)
    expect(tester.valid_signature?("sha256=wrong")).to be(false)
  end
end
