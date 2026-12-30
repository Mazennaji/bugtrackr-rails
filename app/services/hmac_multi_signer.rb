require "openssl"

class HmacMultiSigner
  def initialize(secret:, message:)
    @secret = secret.to_s
    @message = message.to_s
  end

  def call
    {
      bytes: @message.bytesize,
      sha256: OpenSSL::HMAC.hexdigest("SHA256", @secret, @message),
      sha384: OpenSSL::HMAC.hexdigest("SHA384", @secret, @message),
      sha512: OpenSSL::HMAC.hexdigest("SHA512", @secret, @message)
    }
  end
end
