class MemberActivityBalancer
  def initialize(project:, team:, days_window: 30)
    @project = project
    @team = team
    @days_window = days_window.to_i.clamp(7, 90)
  end

  def call
    members = @team ? @team.users.order(:name).to_a : []
    since = @days_window.days.ago

    rows = members.map do |user|
      events = Activity.joins(issue: :column)
                       .where(columns: { project_id: @project.id }, user_id: user.id)
                       .where("activities.created_at >= ?", since)
                       .count
      { user: user, event_count: events }
    end.sort_by { |r| -r[:event_count] }

    {
      days_window: @days_window,
      member_count: rows.size,
      rows: rows
    }
  end
end
