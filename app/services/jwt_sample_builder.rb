class JwtSampleBuilder
  def initialize(user_id:, ttl_minutes: 60)
    @user_id = user_id.to_i
    @ttl_minutes = [ [ ttl_minutes.to_i, 1 ].max, 10_080 ].min
  end

  def call
    exp = @ttl_minutes.minutes.from_now
    token = JsonWebToken.encode({ user_id: @user_id }, exp)
    {
      user_id: @user_id,
      expires_at: exp.utc.iso8601,
      token: token,
      auth_header: "Authorization: Bearer #{token}"
    }
  end
end
