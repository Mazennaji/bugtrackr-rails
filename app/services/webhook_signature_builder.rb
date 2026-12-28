require "openssl"

class WebhookSignatureBuilder
  def initialize(payload:, secret:)
    @payload = payload.to_s
    @secret = secret.to_s
  end

  def call
    digest = OpenSSL::HMAC.hexdigest("SHA256", @secret, @payload)
    {
      algorithm: "HMAC-SHA256",
      signature_header: "sha256=#{digest}",
      digest: digest,
      payload_bytes: @payload.bytesize
    }
  end
end
