class CryptoDiagnosticsTool
  def call
    {
      openssl_version: OpenSSL::OPENSSL_VERSION,
      bcrypt_cost: BCrypt::Engine.cost,
      sample_hex_secret: SecureRandom.hex(32),
      sample_urlsafe_token: SecureRandom.urlsafe_base64(24)
    }
  end
end
