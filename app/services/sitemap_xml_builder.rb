class SitemapXmlBuilder
  PUBLIC_PATHS = %w[/ /docs /status /login /register /forgot_password].freeze

  def initialize(base_url:)
    @base_url = base_url.to_s.chomp("/")
  end

  def call
    urls = PUBLIC_PATHS.map do |path|
      "  <url><loc>#{ERB::Util.html_escape("#{@base_url}#{path}")}</loc></url>"
    end
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
      #{urls.join("\n")}
      </urlset>
    XML
  end
end
