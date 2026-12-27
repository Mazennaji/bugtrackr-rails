class AcceptanceCriteriaAuditor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i
  CRITERIA_PATTERN = /(acceptance criteria|given\b.*\bwhen\b|expected:|-\s*\[\s*[x ]\s*\])/im

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column, :subtasks).reject { |i| done_column?(i.column) }
    missing = open_issues.reject do |issue|
      issue.subtasks.any? || issue.description.to_s.match?(CRITERIA_PATTERN)
    end

    covered = open_issues.size - missing.size
    coverage_pct = open_issues.empty? ? 100.0 : ((covered.to_f / open_issues.size) * 100).round(1)

    {
      total_open: open_issues.size,
      covered_count: covered,
      missing_count: missing.size,
      coverage_pct: coverage_pct,
      missing_issues: missing
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
