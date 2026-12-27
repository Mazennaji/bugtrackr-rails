class BulkPriorityUpdater
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column, :assignee).reject { |i| done_column?(i.column) }
    unset_issues = open_issues.select { |i| i.priority.blank? }

    {
      open_count: open_issues.size,
      unset_count: unset_issues.size,
      issues: open_issues.sort_by { |i| [ i.priority.blank? ? 0 : 1, -i.created_at.to_i ] }
    }
  end

  def apply!(issue_ids:, priority:, actor:)
    return 0 unless Issue::PRIORITIES.include?(priority)

    issues = @project.issues.where(id: issue_ids).to_a
    issues.each do |issue|
      issue.update!(priority: priority)
      issue.record_activity!(user: actor, action: "updated", metadata: { bulk_priority: priority })
    end
    issues.size
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
