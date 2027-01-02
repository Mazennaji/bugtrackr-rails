require "rails_helper"

RSpec.describe StrictTransportInspector do
  it "builds HSTS and cross-domain policy headers" do
    res = described_class.new(max_age: 31_536_000, include_subdomains: true, cross_domain: "none").call
    expect(res[:headers]).to include("Strict-Transport-Security: max-age=31536000; includeSubDomains")
    expect(res[:headers]).to include("X-Permitted-Cross-Domain-Policies: none")
  end
end
