require "rails_helper"

RSpec.describe CorsHeaderBuilder do
  it "builds default CORS headers without credentials" do
    res = described_class.new.call
    expect(res[:headers]).to include("Access-Control-Allow-Origin: https://app.bugtrackr.dev")
    expect(res[:headers]).to include("Access-Control-Allow-Methods: GET, POST")
    expect(res[:headers].none? { |h| h.include?("Credentials") }).to be(true)
  end

  it "includes credentials header when enabled with a non-wildcard origin" do
    res = described_class.new(origin: "https://client.dev", methods: %w[GET DELETE], credentials: true).call
    expect(res[:headers]).to include("Access-Control-Allow-Credentials: true")
    expect(res[:headers]).to include("Access-Control-Allow-Methods: GET, DELETE")
  end
end
