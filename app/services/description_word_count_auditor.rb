class DescriptionWordCountAuditor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }
    word_counts = open_issues.map { |i| i.description.to_s.scan(/\S+/).size }
    avg_words = word_counts.empty? ? 0.0 : (word_counts.sum.to_f / word_counts.size).round(1)
    empty_count = word_counts.count(&:zero?)

    {
      total_open: open_issues.size,
      avg_words: avg_words,
      empty_count: empty_count
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
