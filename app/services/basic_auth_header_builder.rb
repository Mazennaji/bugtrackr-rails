require "base64"

class BasicAuthHeaderBuilder
  def initialize(username:, password:)
    @username = username.to_s
    @password = password.to_s
  end

  def call
    encoded = Base64.strict_encode64("#{@username}:#{@password}")
    {
      encoded: encoded,
      header: "Authorization: Basic #{encoded}"
    }
  end
end
