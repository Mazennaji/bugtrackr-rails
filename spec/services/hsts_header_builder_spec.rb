require "rails_helper"

RSpec.describe HstsHeaderBuilder do
  it "builds a Strict-Transport-Security header with directives" do
    result = described_class.new(max_age: 31_536_000, include_subdomains: true, preload: true).call
    expect(result[:header]).to eq("Strict-Transport-Security: max-age=31536000; includeSubDomains; preload")
  end
end
