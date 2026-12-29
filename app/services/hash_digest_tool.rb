require "digest"

class HashDigestTool
  def initialize(input:)
    @input = input.to_s
  end

  def call
    {
      bytes: @input.bytesize,
      sha256: Digest::SHA256.hexdigest(@input),
      sha512: Digest::SHA512.hexdigest(@input),
      sha1: Digest::SHA1.hexdigest(@input),
      md5: Digest::MD5.hexdigest(@input)
    }
  end
end
