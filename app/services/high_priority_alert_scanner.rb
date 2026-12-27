class HighPriorityAlertScanner
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_urgent = @project.issues
                          .where(priority: %w[critical high])
                          .includes(:column)
                          .reject { |i| done_column?(i.column) }

    flagged = open_urgent.select { |i| i.assignee_id.nil? || i.due_date.nil? }

    {
      total_urgent: open_urgent.size,
      flagged_count: flagged.size,
      flagged_issues: flagged
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
