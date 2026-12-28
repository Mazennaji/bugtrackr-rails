class JwtTokenInspector
  def initialize(token:)
    @token = token.to_s.strip
  end

  def call
    return { valid: false, error: "No token provided" } if @token.blank?

    decoded = JsonWebToken.decode(@token)
    {
      valid: true,
      payload: decoded,
      expires_at: decoded[:exp] ? Time.at(decoded[:exp]).utc.iso8601 : nil
    }
  rescue StandardError => e
    { valid: false, error: e.message }
  end
end
