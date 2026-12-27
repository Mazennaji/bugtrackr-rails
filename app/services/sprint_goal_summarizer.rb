class SprintGoalSummarizer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.where(status: %w[active planned]).includes(issues: :column).order(created_at: :desc).to_a

    rows = sprints.map do |sprint|
      total = sprint.issues.size
      done = sprint.issues.count { |i| done_column?(i.column) }
      unassigned = sprint.issues.count { |i| i.assignee_id.nil? && !done_column?(i.column) }
      {
        sprint: sprint,
        total_issues: total,
        done_issues: done,
        unassigned_open: unassigned,
        progress_pct: total.zero? ? 0.0 : ((done.to_f / total) * 100).round(1)
      }
    end

    {
      sprint_count: rows.size,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
