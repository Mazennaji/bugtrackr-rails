class IdleMemberScanner
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, team:, days_window: 14)
    @project = project
    @team = team
    @days_window = days_window.to_i.clamp(7, 90)
  end

  def call
    members = @team ? @team.users.order(:name).to_a : []
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }
    since = @days_window.days.ago

    idle = members.select do |user|
      assigned = open_issues.any? { |i| i.assignee_id == user.id }
      recent_act = Activity.joins(issue: :column).where(columns: { project_id: @project.id }, user_id: user.id).where("activities.created_at >= ?", since).exists?
      !assigned && !recent_act
    end

    {
      days_window: @days_window,
      idle_count: idle.size,
      idle_members: idle
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
