class BulkDueDateUpdater
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    undated = @project.issues.where(due_date: nil).includes(:column).reject { |i| done_column?(i.column) }
    {
      undated_count: undated.size,
      issues: undated
    }
  end

  def apply!(issue_ids:, due_date:, actor:)
    return 0 if due_date.blank?

    issues = @project.issues.where(id: issue_ids).to_a
    issues.each do |issue|
      issue.update!(due_date: due_date)
      issue.record_activity!(user: actor, action: "updated", metadata: { bulk_due_date: due_date.to_s })
    end
    issues.size
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
