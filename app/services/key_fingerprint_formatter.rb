require "digest"
require "base64"

class KeyFingerprintFormatter
  def initialize(material:)
    @material = material.to_s
  end

  def call
    sha256_b64 = Base64.strict_encode64(Digest::SHA256.digest(@material)).delete_suffix("=")
    md5_colon = Digest::MD5.hexdigest(@material).scan(/../).join(":")

    {
      bytes: @material.bytesize,
      sha256_fingerprint: "SHA256:#{sha256_b64}",
      md5_fingerprint: md5_colon
    }
  end
end
