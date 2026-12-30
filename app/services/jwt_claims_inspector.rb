class JwtClaimsInspector
  def initialize(subject: "user:1", ttl_minutes: 60)
    @subject = subject.to_s.strip.presence || "user:1"
    @ttl_minutes = [ [ ttl_minutes.to_i, 1 ].max, 43_200 ].min
  end

  def call
    now = Time.current.utc
    exp = now + @ttl_minutes.minutes
    {
      sub: @subject,
      iat: now.to_i,
      nbf: now.to_i,
      exp: exp.to_i,
      ttl_minutes: @ttl_minutes,
      expires_iso: exp.iso8601
    }
  end
end
