require "digest"

class HashDigestGenerator
  def initialize(text:)
    @text = text.to_s
  end

  def call
    {
      length: @text.bytesize,
      sha256: Digest::SHA256.hexdigest(@text),
      sha512: Digest::SHA512.hexdigest(@text),
      md5: Digest::MD5.hexdigest(@text)
    }
  end
end
