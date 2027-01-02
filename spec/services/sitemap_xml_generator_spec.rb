require "rails_helper"

RSpec.describe SitemapXmlGenerator do
  it "generates a sitemap.xml urlset from newline-separated URLs" do
    res = described_class.new(urls_text: "https://bugtrackr.dev/\nhttps://bugtrackr.dev/commands", priority: "0.9").call
    expect(res[:url_count]).to eq(2)
    expect(res[:xml]).to include("<loc>https://bugtrackr.dev/</loc>")
    expect(res[:xml]).to include("<priority>0.9</priority>")
  end
end
