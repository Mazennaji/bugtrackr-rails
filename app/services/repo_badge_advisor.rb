class RepoBadgeAdvisor
  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    total_issues = @project.issues.count
    done_count = @project.issues.joins(:column).where("LOWER(columns.name) IN (?)", %w[done closed resolved complete completed]).count
    templates_count = @project.issue_templates.count
    webhooks_count = @project.webhooks.where(active: true).count
    members_count = @team ? @team.users.count : 0

    milestones = [
      { name: "Issue Tracker Active", achieved: total_issues >= 5, detail: "#{total_issues} issue(s) tracked" },
      { name: "Delivery Shipper", achieved: done_count >= 1, detail: "#{done_count} completed issue(s)" },
      { name: "Template Standardization", achieved: templates_count >= 1, detail: "#{templates_count} template(s)" },
      { name: "Automation Connected", achieved: webhooks_count >= 1, detail: "#{webhooks_count} active webhook(s)" },
      { name: "Team Collaboration", achieved: members_count >= 2, detail: "#{members_count} team member(s)" }
    ]

    {
      achieved_count: milestones.count { |m| m[:achieved] },
      total_count: milestones.size,
      milestones: milestones
    }
  end
end
