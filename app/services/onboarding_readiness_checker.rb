class OnboardingReadinessChecker
  def initialize(team:, project:, user:)
    @team = team
    @project = project
    @user = user
  end

  def call
    checks = [
      build_check(
        title: "Create Team Workspace",
        done: @team.present?,
        detail: @team ? "Active team: #{@team.name}" : "Create a team to organize projects and roles.",
        action_label: "Team Settings",
        route_key: :team
      ),
      build_check(
        title: "Invite Collaborators (2+ Members)",
        done: @team.present? && @team.team_members.count >= 2,
        detail: @team ? "#{@team.team_members.count} member(s) in #{@team.name}" : "Invite teammates via email or token.",
        action_label: "Invite Members",
        route_key: :team
      ),
      build_check(
        title: "Configure Kanban Columns (3+ Stages)",
        done: @project.present? && @project.columns.count >= 3,
        detail: @project ? "#{@project.columns.count} stage column(s) configured" : "Set up To Do, In Progress, and Done columns.",
        action_label: "Open Board",
        route_key: :board
      ),
      build_check(
        title: "Seed Color Labels (3+ Labels)",
        done: @project.present? && @project.labels.count >= 3,
        detail: @project ? "#{@project.labels.count} label(s) defined" : "Create or seed standard project labels.",
        action_label: "Labels Studio",
        route_key: :labels
      ),
      build_check(
        title: "Prepare Issue Templates",
        done: @project.present? && @project.issue_templates.exists?,
        detail: @project ? "#{@project.issue_templates.count} template(s) available" : "Seed starter bug and feature templates.",
        action_label: "Templates Studio",
        route_key: :templates
      ),
      build_check(
        title: "Launch an Active Sprint",
        done: @project.present? && @project.sprints.where(status: "active").exists?,
        detail: @project ? "#{@project.sprints.where(status: 'active').count} active sprint(s)" : "Start a sprint to unlock burndown and velocity.",
        action_label: "Manage Sprints",
        route_key: :sprints
      ),
      build_check(
        title: "Track Issues With Owners & Deadlines",
        done: @project.present? && @project.issues.where.not(assignee_id: nil).where.not(due_date: nil).exists?,
        detail: "Assign owners and due dates for calendar and SLA alerts.",
        action_label: "Create Issue",
        route_key: :new_issue
      ),
      build_check(
        title: "Configure Profile Avatar or Webhooks",
        done: (@user&.avatar&.attached? || (@project.present? && @project.webhooks.exists?)) ? true : false,
        detail: "Personalize your avatar or connect an outgoing HMAC webhook.",
        action_label: "Webhooks & Profile",
        route_key: :webhooks
      )
    ]

    completed = checks.count { |c| c[:done] }
    pct = ((completed.to_f / checks.size) * 100).round

    {
      completed_count: completed,
      total_count: checks.size,
      progress_pct: pct,
      checks: checks
    }
  end

  private

  def build_check(title:, done:, detail:, action_label:, route_key:)
    {
      title: title,
      done: done,
      detail: detail,
      action_label: action_label,
      route_key: route_key
    }
  end
end
