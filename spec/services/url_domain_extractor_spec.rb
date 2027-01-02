require "rails_helper"

RSpec.describe UrlDomainExtractor do
  it "extracts scheme, subdomain, root domain, TLD, and port" do
    result = described_class.new(url: "https://api.v1.bugtrackr.dev:8443/issues").call
    expect(result[:valid]).to be(true)
    expect(result[:subdomain]).to eq("api.v1")
    expect(result[:root_domain]).to eq("bugtrackr.dev")
    expect(result[:tld]).to eq("dev")
    expect(result[:port]).to eq(8443)
  end
end
