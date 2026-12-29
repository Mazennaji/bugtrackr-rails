require "base64"
require "uri"

class EncodingTransformTool
  def initialize(input:)
    @input = input.to_s
  end

  def call
    {
      base64_encoded: Base64.strict_encode64(@input),
      urlsafe_base64: Base64.urlsafe_encode64(@input, padding: false),
      url_encoded: URI.encode_www_form_component(@input),
      base64_decoded: safe_base64_decode(@input)
    }
  end

  private

  def safe_base64_decode(str)
    return "" if str.strip.empty?

    Base64.strict_decode64(str.strip).encode("UTF-8", invalid: :replace, undef: :replace)
  rescue ArgumentError
    "(not valid strict Base64)"
  end
end
