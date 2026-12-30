require "rails_helper"

RSpec.describe CurlCommandBuilder do
  it "builds a curl command with method, Bearer token, and JSON body" do
    result = described_class.new(method: "POST", url: "https://api.example.com/issues", token: "tok", body: '{"title":"Bug"}').call
    expect(result[:method]).to eq("POST")
    expect(result[:command]).to include("curl -X POST 'https://api.example.com/issues'")
    expect(result[:command]).to include("Authorization: Bearer tok")
    expect(result[:command]).to include('-d \'{"title":"Bug"}\'')
  end
end
