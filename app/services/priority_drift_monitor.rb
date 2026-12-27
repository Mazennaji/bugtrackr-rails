class PriorityDriftMonitor
  def initialize(project:, days_window: 30)
    @project = project
    @days_window = days_window
  end

  def call
    issue_ids = @project.issues.select(:id)
    events = Activity.where(issue_id: issue_ids)
                     .where("created_at >= ?", @days_window.days.ago)
                     .where(action: "updated")
                     .includes(:issue, :user)
                     .order(created_at: :desc)
                     .limit(100)
                     .select { |e| e.metadata.to_s.include?("priority") }
                     .first(50)

    counts_by_issue = events.group_by(&:issue_id).transform_values(&:size)
    thrashing = counts_by_issue.select { |_, c| c >= 2 }.keys

    {
      events: events,
      total_events: events.size,
      thrashing_issue_ids: thrashing,
      days_window: @days_window
    }
  end
end
