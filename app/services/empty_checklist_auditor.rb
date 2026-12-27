class EmptyChecklistAuditor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    urgent_open = @project.issues
                          .where(priority: %w[critical high])
                          .includes(:column, :subtasks)
                          .reject { |i| done_column?(i.column) }

    empty_list = urgent_open.select { |i| i.subtasks.empty? }

    {
      total_urgent: urgent_open.size,
      empty_count: empty_list.size,
      issues: empty_list
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
