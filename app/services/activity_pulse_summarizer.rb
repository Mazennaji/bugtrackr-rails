class ActivityPulseSummarizer
  def initialize(project:, days_window: 30)
    @project = project
    @days_window = days_window.to_i.clamp(7, 90)
  end

  def call
    since = @days_window.days.ago
    activities = Activity.joins(issue: :column)
                         .where(columns: { project_id: @project.id })
                         .where("activities.created_at >= ?", since)
                         .to_a

    by_action = activities.group_by(&:action).transform_values(&:size).sort_by { |_, v| -v }.to_h
    by_day = activities.group_by { |a| a.created_at.to_date.to_s }.transform_values(&:size).sort_by { |_, v| -v }.first(5)

    {
      days_window: @days_window,
      total_events: activities.size,
      by_action: by_action,
      peak_days: by_day
    }
  end
end
