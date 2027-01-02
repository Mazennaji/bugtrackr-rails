require "uri"

class UrlDomainExtractor
  def initialize(url:)
    @url = url.to_s.strip
  end

  def call
    return { valid: false, error: "URL cannot be empty" } if @url.empty?

    uri = URI.parse(@url)
    host = uri.host.to_s
    return { valid: false, error: "Missing host in URL" } if host.empty?

    labels = host.split(".")
    tld = labels.size >= 2 ? labels.last : "(none)"
    root = labels.size >= 2 ? labels.last(2).join(".") : host
    subdomain = labels.size > 2 ? labels[0..-3].join(".") : "(none)"

    {
      valid: true,
      scheme: uri.scheme,
      host: host,
      subdomain: subdomain,
      root_domain: root,
      tld: tld,
      port: uri.port
    }
  rescue URI::InvalidURIError => e
    { valid: false, error: e.message }
  end
end
