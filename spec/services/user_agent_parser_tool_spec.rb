require "rails_helper"

RSpec.describe UserAgentParserTool do
  it "identifies client family, OS, and bot status" do
    browser = described_class.new(user_agent: "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0.0.0").call
    expect(browser[:client]).to eq("Google Chrome")
    expect(browser[:os]).to eq("Windows")
    expect(browser[:bot]).to be(false)

    cli = described_class.new(user_agent: "curl/8.4.0").call
    expect(cli[:client]).to eq("cURL")
    expect(cli[:bot]).to be(true)
  end
end
