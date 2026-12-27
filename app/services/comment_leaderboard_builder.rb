class CommentLeaderboardBuilder
  def initialize(project:, days_window: 30)
    @project = project
    @days_window = days_window.to_i.clamp(7, 180)
  end

  def call
    since = @days_window.days.ago
    comments = Comment.joins(issue: :column)
                      .where(columns: { project_id: @project.id })
                      .where("comments.created_at >= ?", since)
                      .includes(:user)
                      .to_a

    leaders = comments.group_by(&:user).map do |user, list|
      { user: user, comment_count: list.size }
    end.sort_by { |r| -r[:comment_count] }

    {
      days_window: @days_window,
      total_comments: comments.size,
      leaders: leaders
    }
  end
end
