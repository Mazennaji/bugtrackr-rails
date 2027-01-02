require "erb"

class SitemapXmlGenerator
  def initialize(urls_text:, priority: "0.8")
    @urls = urls_text.to_s.lines.map(&:strip).reject(&:empty?)
    @priority = priority.to_s.strip.presence || "0.8"
  end

  def call
    entries = @urls.map do |url|
      escaped = ERB::Util.html_escape(url)
      "  <url>\n    <loc>#{escaped}</loc>\n    <priority>#{ERB::Util.html_escape(@priority)}</priority>\n  </url>"
    end

    xml = [
      '<?xml version="1.0" encoding="UTF-8"?>',
      '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
      entries,
      "</urlset>"
    ].flatten.join("\n")

    { url_count: @urls.size, xml: xml }
  end
end
