require "base64"

class DataUriEncoder
  def initialize(mime: "text/plain", content:)
    @mime = mime.to_s.strip.presence || "text/plain"
    @content = content.to_s
  end

  def call
    encoded = Base64.strict_encode64(@content)
    {
      mime: @mime,
      bytes: @content.bytesize,
      data_uri: "data:#{@mime};base64,#{encoded}"
    }
  end
end
