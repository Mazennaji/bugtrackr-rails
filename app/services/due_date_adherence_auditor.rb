class DueDateAdherenceAuditor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    done_with_due = @project.issues
                            .includes(:column)
                            .where.not(due_date: nil)
                            .select { |i| done_column?(i.column) }

    on_time = done_with_due.count { |i| i.updated_at <= i.due_date }
    total = done_with_due.size
    adherence_pct = total.zero? ? 100.0 : ((on_time.to_f / total) * 100).round(1)

    {
      total_evaluated: total,
      on_time_count: on_time,
      late_count: total - on_time,
      adherence_pct: adherence_pct
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
