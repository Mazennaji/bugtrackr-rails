class RegexEscapeTool
  def initialize(input:)
    @input = input.to_s
  end

  def call
    {
      raw: @input,
      escaped: Regexp.escape(@input),
      anchored: "\\A#{Regexp.escape(@input)}\\z"
    }
  end
end
