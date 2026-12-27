class ProjectMomentumCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, now: Time.current)
    @project = project
    @now = now
  end

  def call
    done_issues = @project.issues.includes(:column).select { |i| done_column?(i.column) }
    recent_start = @now - 14.days
    prior_start = @now - 28.days

    recent_count = done_issues.count { |i| i.updated_at >= recent_start }
    prior_count = done_issues.count { |i| i.updated_at >= prior_start && i.updated_at < recent_start }

    delta_pct = if prior_count.zero?
                  recent_count.positive? ? 100.0 : 0.0
    else
                  (((recent_count - prior_count).to_f / prior_count) * 100).round(1)
    end

    trend = if delta_pct > 10.0
              :accelerating
    elsif delta_pct < -10.0
              :slowing
    else
              :steady
    end

    {
      recent_14d: recent_count,
      prior_14d: prior_count,
      delta_pct: delta_pct,
      trend: trend
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
