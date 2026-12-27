class SpecClarityAuditor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, min_chars: 30)
    @project = project
    @min_chars = min_chars.to_i.clamp(10, 500)
  end

  def call
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }
    unclear = open_issues.select { |i| i.description.to_s.strip.length < @min_chars }
    clear_count = open_issues.size - unclear.size
    clarity_pct = open_issues.empty? ? 100.0 : ((clear_count.to_f / open_issues.size) * 100).round(1)

    {
      min_chars: @min_chars,
      total_open: open_issues.size,
      unclear_count: unclear.size,
      clarity_pct: clarity_pct,
      unclear_issues: unclear
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
