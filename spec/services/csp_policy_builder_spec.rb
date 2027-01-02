require "rails_helper"

RSpec.describe CspPolicyBuilder do
  it "builds a Content-Security-Policy header from directives" do
    result = described_class.new(default_src: "'self'", script_src: "'self' https://cdn.example.com").call
    expect(result[:header]).to include("Content-Security-Policy: default-src 'self'; script-src 'self' https://cdn.example.com")
  end
end
