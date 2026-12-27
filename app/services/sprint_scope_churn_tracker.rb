class SprintScopeChurnTracker
  def initialize(project:, days_window: 14)
    @project = project
    @days_window = days_window
  end

  def call
    active_sprint = @project.sprints.where(status: "active").order(created_at: :desc).first
    return { active_sprint: nil, events: [], churn_count: 0 } unless active_sprint

    issue_ids = active_sprint.issues.select(:id)
    events = Activity.where(issue_id: issue_ids)
                     .where("created_at >= ?", @days_window.days.ago)
                     .where(action: %w[moved updated])
                     .includes(:issue, :user)
                     .order(created_at: :desc)
                     .limit(50)
                     .to_a

    {
      active_sprint: active_sprint,
      events: events,
      churn_count: events.size,
      days_window: @days_window
    }
  end
end
