class RegexTesterTool
  def initialize(pattern:, text:)
    @pattern = pattern.to_s
    @text = text.to_s
  end

  def call
    return { valid: false, error: "Pattern is empty" } if @pattern.empty?

    regex = Regexp.new(@pattern)
    match = regex.match(@text)
    {
      valid: true,
      matched: !match.nil?,
      full_match: match ? match[0] : nil,
      captures: match ? match.captures : []
    }
  rescue RegexpError => e
    { valid: false, error: e.message }
  end
end
