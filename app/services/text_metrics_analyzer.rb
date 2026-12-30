class TextMetricsAnalyzer
  def initialize(text:)
    @text = text.to_s
  end

  def call
    words = @text.scan(/\S+/).size
    lines = @text.empty? ? 0 : @text.lines.size
    minutes = (words / 200.0).ceil

    {
      characters: @text.length,
      words: words,
      lines: lines,
      reading_minutes: [ minutes, 1 ].max
    }
  end
end
