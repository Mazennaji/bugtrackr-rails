class CharCodepointInspector
  def initialize(text:)
    @text = text.to_s
  end

  def call
    chars = @text.chars.first(40).map do |ch|
      { char: ch, codepoint: format("U+%04X", ch.ord), bytes: ch.bytesize }
    end

    {
      length: @text.length,
      bytesize: @text.bytesize,
      ascii_only: @text.ascii_only?,
      characters: chars
    }
  end
end
