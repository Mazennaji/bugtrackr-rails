class RegexPatternTester
  def initialize(pattern:, text:)
    @pattern = pattern.to_s
    @text = text.to_s
  end

  def call
    return { valid: false, error: "Pattern cannot be empty", matched: false, matches: [] } if @pattern.empty?

    regex = Regexp.new(@pattern)
    matches = @text.scan(regex).flatten.first(25)
    {
      valid: true,
      matched: regex.match?(@text),
      match_count: matches.size,
      matches: matches
    }
  rescue RegexpError => e
    { valid: false, error: e.message, matched: false, matches: [] }
  end
end
