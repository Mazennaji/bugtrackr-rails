class AfterHoursActivityAnalyzer
  def initialize(project:, days_window: 14)
    @project = project
    @days_window = days_window.to_i.clamp(7, 90)
  end

  def call
    since = @days_window.days.ago
    comments = Comment.joins(issue: :column)
                      .where(columns: { project_id: @project.id })
                      .where("comments.created_at >= ?", since)
                      .includes(:user, :issue)
                      .to_a

    after_hours = comments.select { |c| off_hours?(c.created_at) }
    by_user = after_hours.group_by(&:user).map do |user, list|
      {
        user: user,
        count: list.size,
        weekend_count: list.count { |c| c.created_at.saturday? || c.created_at.sunday? }
      }
    end.sort_by { |r| -r[:count] }

    pct = comments.empty? ? 0.0 : ((after_hours.size.to_f / comments.size) * 100).round(1)

    {
      days_window: @days_window,
      total_comments: comments.size,
      after_hours_count: after_hours.size,
      after_hours_pct: pct,
      by_user: by_user
    }
  end

  private

  def off_hours?(timestamp)
    t = timestamp.utc
    t.saturday? || t.sunday? || t.hour < 8 || t.hour >= 19
  end
end
