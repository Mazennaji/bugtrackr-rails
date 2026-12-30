class SecurityHeaderPresetBuilder
  def initialize(origin: "https://app.bugtrackr.local")
    @origin = origin.to_s.strip.presence || "https://app.bugtrackr.local"
  end

  def call
    {
      origin: @origin,
      headers: {
        "Strict-Transport-Security" => "max-age=31536000; includeSubDomains",
        "X-Frame-Options" => "DENY",
        "X-Content-Type-Options" => "nosniff",
        "Referrer-Policy" => "strict-origin-when-cross-origin",
        "Content-Security-Policy" => "default-src 'self'; img-src 'self' data:; style-src 'self' 'unsafe-inline'",
        "Access-Control-Allow-Origin" => @origin
      }
    }
  end
end
