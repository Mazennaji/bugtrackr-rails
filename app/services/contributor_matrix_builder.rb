class ContributorMatrixBuilder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    memberships = @team ? @team.team_members.includes(:user).to_a : []
    issues = @project.issues.includes(:column).to_a
    open_issues = issues.reject { |i| done_column?(i.column) }

    rows = memberships.map do |tm|
      user = tm.user
      assigned_open = open_issues.count { |i| i.assignee_id == user.id }
      comments_count = Comment.joins(issue: :column).where(columns: { project_id: @project.id }, user_id: user.id).count
      worklog_mins = Worklog.joins(issue: :column).where(columns: { project_id: @project.id }, user_id: user.id).sum(:minutes)
      {
        user: user,
        role: tm.role,
        assigned_open: assigned_open,
        comments_count: comments_count,
        worklog_hours: (worklog_mins / 60.0).round(1)
      }
    end.sort_by { |r| -r[:assigned_open] }

    {
      member_count: rows.size,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
