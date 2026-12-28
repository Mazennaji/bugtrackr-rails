class WebhookSignatureTester
  def initialize(secret:, payload:)
    @secret = secret.to_s
    @payload = payload.to_s
  end

  def call
    digest = OpenSSL::HMAC.hexdigest("SHA256", @secret, @payload)
    {
      header_name: "X-BugTrackr-Signature",
      signature: "sha256=#{digest}",
      payload_bytes: @payload.bytesize
    }
  end

  def valid_signature?(provided)
    expected = call[:signature]
    ActiveSupport::SecurityUtils.secure_compare(expected, provided.to_s.strip)
  rescue ArgumentError
    false
  end
end
