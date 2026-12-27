class ExecutiveSummaryBuilder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    all_issues = @project.issues.includes(:column).to_a
    done_count = all_issues.count { |i| done_column?(i.column) }
    open_count = all_issues.size - done_count
    critical_open = all_issues.count { |i| !done_column?(i.column) && i.priority == "critical" }
    active_sprint = @project.sprints.where(status: "active").order(created_at: :desc).first
    team_size = @team ? @team.users.count : 0

    markdown = <<~MD
      # Executive Summary: #{@project.name}

      - **Open Issues**: #{open_count}
      - **Completed Issues**: #{done_count}
      - **Open Critical**: #{critical_open}
      - **Active Sprint**: #{active_sprint ? active_sprint.name : 'None'}
      - **Team Size**: #{team_size} member(s)
    MD

    {
      open_count: open_count,
      done_count: done_count,
      critical_open: critical_open,
      active_sprint: active_sprint,
      team_size: team_size,
      markdown: markdown
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
