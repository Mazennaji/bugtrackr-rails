class UnassignedUrgentQueue
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    urgent = @project.issues
                     .where(assignee_id: nil, priority: %w[critical high])
                     .includes(:column, :labels)
                     .reject { |i| done_column?(i.column) }
                     .sort_by { |i| [ i.priority == "critical" ? 0 : 1, i.created_at ] }

    {
      total_urgent: urgent.size,
      critical_count: urgent.count { |i| i.priority == "critical" },
      high_count: urgent.count { |i| i.priority == "high" },
      issues: urgent
    }
  end

  def claim!(issue, actor:)
    issue.update!(assignee: actor)
    issue.record_activity!(user: actor, action: "assigned", metadata: { claimed_from_urgent_queue: true })
    issue
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
