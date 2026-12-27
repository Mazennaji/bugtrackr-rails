class DeploymentWindowGuard
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column, :labels, :blockers).reject { |i| done_column?(i.column) }

    critical_open = open_issues.select { |i| i.priority == "critical" }
    overdue_high = open_issues.select { |i| %w[critical high].include?(i.priority) && i.due_date.present? && i.due_date < Time.current }
    incident_labeled = open_issues.select { |i| i.labels.any? { |l| l.name.to_s.downcase.match?(/incident|outage|hotfix|blocker/) } }

    checks = [
      {
        name: "Zero Open Critical Issues",
        passed: critical_open.empty?,
        detail: "#{critical_open.size} critical issue(s) open"
      },
      {
        name: "Zero Active Incident/Hotfix Labels",
        passed: incident_labeled.empty?,
        detail: "#{incident_labeled.size} incident/hotfix issue(s) active"
      },
      {
        name: "Zero Overdue High-Priority Work",
        passed: overdue_high.empty?,
        detail: "#{overdue_high.size} overdue high/critical issue(s)"
      }
    ]

    failed_count = checks.count { |c| !c[:passed] }
    signal = if critical_open.any? || incident_labeled.any?
               :red
    elsif failed_count.positive?
               :yellow
    else
               :green
    end

    {
      signal: signal,
      safe_to_deploy: signal == :green,
      checks: checks,
      blocking_issues: (critical_open + incident_labeled).uniq(&:id)
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
