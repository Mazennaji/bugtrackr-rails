class TopCommentersAnalyzer
  def initialize(project:, days_window: 30)
    @project = project
    @days_window = days_window
  end

  def call
    issue_ids = @project.issues.select(:id)
    comments = Comment.where(issue_id: issue_ids)
                      .where("created_at >= ?", @days_window.days.ago)
                      .includes(:user)
                      .to_a

    grouped = comments.group_by(&:user)
    leaders = grouped.map do |user, list|
      avg_len = (list.sum { |c| c.body.to_s.length }.to_f / list.size).round(0)
      { user: user, count: list.size, avg_length: avg_len }
    end.sort_by { |r| -r[:count] }

    { leaders: leaders, total_comments: comments.size, days_window: @days_window }
  end
end
