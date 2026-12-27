class WorkloadAlertScanner
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    members = @team ? @team.users.order(:name).to_a : []
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }

    counts = members.map do |user|
      { user: user, open_count: open_issues.count { |i| i.assignee_id == user.id } }
    end

    avg = counts.empty? ? 0.0 : (counts.sum { |c| c[:open_count] }.to_f / counts.size).round(1)
    threshold = [ avg * 1.8, 3.0 ].max
    alerts = counts.select { |c| c[:open_count] >= threshold }.sort_by { |c| -c[:open_count] }

    {
      team_avg: avg,
      alert_count: alerts.size,
      alerts: alerts,
      all_loads: counts.sort_by { |c| -c[:open_count] }
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
