require "rails_helper"

RSpec.describe RobotsTxtGenerator do
  it "generates a valid robots.txt with disallow rules and sitemap" do
    res = described_class.new(user_agent: "Googlebot", disallow_paths: "/admin\n/private", sitemap_url: "https://example.com/sitemap.xml").call
    expect(res[:rule_count]).to eq(2)
    expect(res[:content]).to include("User-agent: Googlebot")
    expect(res[:content]).to include("Disallow: /admin")
    expect(res[:content]).to include("Sitemap: https://example.com/sitemap.xml")
  end

  it "outputs empty Disallow when no disallow paths are given" do
    res = described_class.new(disallow_paths: "", sitemap_url: "").call
    expect(res[:content]).to eq("User-agent: *\nDisallow:")
  end
end
