class QuickPriorityEscalator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column, :comments).where(priority: %w[low medium]).reject { |i| done_column?(i.column) }
    candidates = open_issues.select do |issue|
      (issue.due_date.present? && issue.due_date < Time.current) || issue.comments.size >= 3
    end

    {
      candidate_count: candidates.size,
      candidates: candidates
    }
  end

  def bump_to_high!(issue, actor:)
    previous = issue.priority.presence || "medium"
    issue.update!(priority: "high")
    issue.record_activity!(user: actor, action: "updated", metadata: { quick_escalated: true, from: previous, to: "high" })
    issue
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
