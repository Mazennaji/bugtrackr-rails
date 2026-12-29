require "uri"

class UrlQueryInspector
  def initialize(url:)
    @url = url.to_s.strip
  end

  def call
    return { valid: false, error: "URL cannot be empty", params: {} } if @url.empty?

    uri = URI.parse(@url)
    params = {}
    if uri.query
      URI.decode_www_form(uri.query).each do |key, value|
        params[key] = params.key?(key) ? Array(params[key]) + [ value ] : value
      end
    end

    {
      valid: true,
      scheme: uri.scheme,
      host: uri.host,
      port: uri.port,
      path: uri.path,
      fragment: uri.fragment,
      params: params
    }
  rescue URI::InvalidURIError => e
    { valid: false, error: e.message, params: {} }
  end
end
