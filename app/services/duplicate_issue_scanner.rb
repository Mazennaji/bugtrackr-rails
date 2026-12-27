class DuplicateIssueScanner
  STOP_WORDS = %w[the a an and or for to in on of with is are be this that].freeze
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, threshold: 0.45)
    @project = project
    @threshold = threshold.to_f.clamp(0.2, 0.95)
  end

  def call
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }
    tokenized = open_issues.map { |i| [ i, tokens_for(i.title) ] }.reject { |_, t| t.empty? }

    pairs = []
    tokenized.each_with_index do |(issue_a, tokens_a), idx|
      ((idx + 1)...tokenized.size).each do |j|
        issue_b, tokens_b = tokenized[j]
        union_size = (tokens_a | tokens_b).size
        next if union_size.zero?

        similarity = ((tokens_a & tokens_b).size.to_f / union_size).round(2)
        next if similarity < @threshold

        pairs << {
          issue_a: issue_a,
          issue_b: issue_b,
          similarity_pct: (similarity * 100).round(0)
        }
      end
    end

    pairs.sort_by! { |p| -p[:similarity_pct] }

    {
      threshold_pct: (@threshold * 100).round(0),
      pair_count: pairs.size,
      pairs: pairs
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def tokens_for(title)
    title.to_s.downcase.scan(/[a-z0-9]+/).reject { |w| w.length < 3 || STOP_WORDS.include?(w) }.uniq
  end
end
