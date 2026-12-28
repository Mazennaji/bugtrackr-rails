require "rails_helper"

RSpec.describe SitemapXmlBuilder do
  it "builds a valid XML sitemap for public routes" do
    xml = described_class.new(base_url: "https://bugtrackr.example.com").call
    expect(xml).to include("<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">")
    expect(xml).to include("https://bugtrackr.example.com/docs")
    expect(xml).to include("https://bugtrackr.example.com/status")
  end
end
