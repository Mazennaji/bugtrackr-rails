class MilestoneSummaryBuilder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.includes(issues: :column).order(created_at: :desc).to_a

    rows = sprints.map do |sprint|
      total = sprint.issues.size
      done = sprint.issues.count { |i| done_column?(i.column) }
      overdue = sprint.issues.count { |i| !done_column?(i.column) && i.due_date.present? && i.due_date < Time.current }
      pct = total.zero? ? 0.0 : ((done.to_f / total) * 100).round(1)

      {
        sprint: sprint,
        total_issues: total,
        done_issues: done,
        open_issues: total - done,
        overdue_issues: overdue,
        completion_pct: pct
      }
    end

    {
      total_sprints: rows.size,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
