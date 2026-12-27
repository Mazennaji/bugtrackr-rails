class ProjectCompletionEtaEstimator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, now: Time.current)
    @project = project
    @now = now
  end

  def call
    all_issues = @project.issues.includes(:column).to_a
    open_count = all_issues.count { |i| !done_column?(i.column) }
    done_last_30d = all_issues.count { |i| done_column?(i.column) && i.updated_at >= @now - 30.days }

    weekly_rate = (done_last_30d / 4.28).round(1)
    est_weeks = weekly_rate.positive? ? (open_count / weekly_rate).ceil : nil

    {
      open_count: open_count,
      done_last_30d: done_last_30d,
      weekly_rate: weekly_rate,
      estimated_weeks: est_weeks
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
