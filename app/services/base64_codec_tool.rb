require "base64"

class Base64CodecTool
  def initialize(text:, mode: "encode")
    @text = text.to_s
    @mode = mode.to_s == "decode" ? "decode" : "encode"
  end

  def call
    output = if @mode == "decode"
               Base64.strict_decode64(@text.strip).force_encoding("UTF-8")
    else
               Base64.strict_encode64(@text)
    end
    { valid: true, mode: @mode, output: output }
  rescue ArgumentError => e
    { valid: false, mode: @mode, error: e.message, output: "" }
  end
end
