class PrioritySkewAnalyzer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }
    total = open_issues.size

    counts = {
      "critical" => open_issues.count { |i| i.priority == "critical" },
      "high" => open_issues.count { |i| i.priority == "high" },
      "medium" => open_issues.count { |i| i.priority == "medium" },
      "low" => open_issues.count { |i| i.priority == "low" },
      "unset" => open_issues.count { |i| i.priority.blank? }
    }

    urgent_total = counts["critical"] + counts["high"]
    urgent_pct = total.zero? ? 0.0 : ((urgent_total.to_f / total) * 100).round(1)
    inflated = total >= 4 && urgent_pct > 50.0

    {
      total_open: total,
      counts: counts,
      urgent_pct: urgent_pct,
      priority_inflation: inflated
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
