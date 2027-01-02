class LineEndingNormalizer
  def initialize(text:, target: "lf")
    @text = text.to_s
    @target = target.to_s == "crlf" ? "crlf" : "lf"
  end

  def call
    crlf_count = @text.scan("\r\n").size
    lf_only_count = @text.gsub("\r\n", "").scan("\n").size
    lf_text = @text.gsub("\r\n", "\n").gsub("\r", "\n")
    normalized = @target == "crlf" ? lf_text.gsub("\n", "\r\n") : lf_text

    {
      target: @target,
      crlf_count: crlf_count,
      lf_only_count: lf_only_count,
      normalized: normalized
    }
  end
end
