require "uri"

class DsnUrlInspector
  def initialize(dsn:)
    @dsn = dsn.to_s.strip
  end

  def call
    return { valid: false, error: "Connection URL cannot be empty" } if @dsn.empty?

    uri = URI.parse(@dsn)
    {
      valid: true,
      scheme: uri.scheme,
      host: uri.host,
      port: uri.port,
      database: uri.path.to_s.delete_prefix("/"),
      username: uri.user,
      password_masked: uri.password ? "[REDACTED]" : nil
    }
  rescue URI::InvalidURIError => e
    { valid: false, error: e.message }
  end
end
