class WorkloadFairnessGauge
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    members = @team ? @team.users.order(:name).to_a : []
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }
    counts = members.map { |u| open_issues.count { |i| i.assignee_id == u.id } }

    ratio = if counts.empty? || counts.max.zero?
              100.0
    else
              ((counts.min.to_f / counts.max) * 100).round(1)
    end

    {
      member_count: members.size,
      min_load: counts.min || 0,
      max_load: counts.max || 0,
      fairness_pct: ratio
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
