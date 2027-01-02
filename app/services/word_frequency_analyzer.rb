class WordFrequencyAnalyzer
  def initialize(text:, limit: 10)
    @text = text.to_s
    @limit = limit.to_i.clamp(1, 50)
  end

  def call
    tokens = @text.downcase.scan(/[a-z0-9_]+/)
    counts = tokens.tally.sort_by { |word, count| [ -count, word ] }.first(@limit)

    {
      total_words: tokens.size,
      unique_words: tokens.uniq.size,
      top_words: counts.map { |word, count| { word: word, count: count } }
    }
  end
end
