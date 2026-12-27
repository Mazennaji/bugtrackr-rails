class IssueChurnAnalyzer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, min_events: 4)
    @project = project
    @min_events = min_events.to_i.clamp(2, 50)
  end

  def call
    open_issues = @project.issues.includes(:column, :activities).reject { |i| done_column?(i.column) }
    churning = open_issues.filter_map do |issue|
      moves = issue.activities.count { |a| %w[moved assigned].include?(a.action) }
      next if moves < @min_events

      { issue: issue, churn_events: moves }
    end.sort_by { |e| -e[:churn_events] }

    {
      min_events: @min_events,
      churning_count: churning.size,
      churning: churning
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
