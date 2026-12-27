class WorklogBurnAnalyzer
  def initialize(project:, days_window: 30)
    @project = project
    @days_window = days_window.to_i.clamp(7, 180)
  end

  def call
    since = @days_window.days.ago
    logs = Worklog.joins(issue: :column)
                  .where(columns: { project_id: @project.id })
                  .where("worklogs.created_at >= ?", since)
                  .includes(:user, :issue)
                  .to_a

    total_minutes = logs.sum(&:minutes)
    by_user = logs.group_by(&:user).map do |user, list|
      mins = list.sum(&:minutes)
      { user: user, minutes: mins, hours: (mins / 60.0).round(1), entries: list.size }
    end.sort_by { |r| -r[:minutes] }

    top_issues = logs.group_by(&:issue).map do |issue, list|
      mins = list.sum(&:minutes)
      { issue: issue, minutes: mins, hours: (mins / 60.0).round(1) }
    end.sort_by { |r| -r[:minutes] }.first(10)

    {
      days_window: @days_window,
      total_minutes: total_minutes,
      total_hours: (total_minutes / 60.0).round(1),
      by_user: by_user,
      top_issues: top_issues
    }
  end
end
