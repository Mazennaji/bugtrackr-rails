class WorkspaceConfigChecker
  def initialize(project:)
    @project = project
  end

  def call
    checks = [
      { name: "At least 3 Board Columns", passed: @project.columns.count >= 3, count: @project.columns.count },
      { name: "At least 3 Project Labels", passed: @project.labels.count >= 3, count: @project.labels.count },
      { name: "At least 1 Issue Template", passed: @project.issue_templates.exists?, count: @project.issue_templates.count },
      { name: "At least 1 Sprint", passed: @project.sprints.exists?, count: @project.sprints.count },
      { name: "At least 1 Active Webhook", passed: @project.webhooks.where(active: true).exists?, count: @project.webhooks.where(active: true).count }
    ]

    passed_count = checks.count { |c| c[:passed] }
    score_pct = ((passed_count.to_f / checks.size) * 100).round(0)

    {
      score_pct: score_pct,
      passed_count: passed_count,
      total_checks: checks.size,
      checks: checks
    }
  end
end
