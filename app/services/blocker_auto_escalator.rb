class BlockerAutoEscalator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column, :blocking_issues).reject { |i| done_column?(i.column) }
    open_ids = open_issues.map(&:id).to_set

    candidates = open_issues.select do |issue|
      %w[low medium].include?(issue.priority) && issue.blocking_issues.any? { |b| open_ids.include?(b.id) }
    end

    {
      candidate_count: candidates.size,
      candidates: candidates
    }
  end

  def escalate!(issue, actor:)
    previous = issue.priority.presence || "medium"
    issue.update!(priority: "high")
    issue.record_activity!(user: actor, action: "updated", metadata: { blocker_escalated: true, from: previous, to: "high" })
    issue
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
