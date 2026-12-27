class SubtaskProgressTracker
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column, :subtasks).reject { |i| done_column?(i.column) }
    with_subtasks = open_issues.select { |i| i.subtasks.any? }

    entries = with_subtasks.map do |issue|
      total = issue.subtasks.size
      done = issue.subtasks.count(&:completed)
      pct = ((done.to_f / total) * 100).round(1)
      {
        issue: issue,
        done_subtasks: done,
        total_subtasks: total,
        progress_pct: pct
      }
    end.sort_by { |e| -e[:progress_pct] }

    near_done = entries.count { |e| e[:progress_pct] >= 80.0 }

    {
      tracked_count: entries.size,
      near_done_count: near_done,
      entries: entries
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
