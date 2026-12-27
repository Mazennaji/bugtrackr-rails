class CommentResponseAuditor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, sla_hours: 24, now: Time.current)
    @project = project
    @sla_hours = sla_hours.to_i.clamp(1, 168)
    @now = now
  end

  def call
    open_issues = @project.issues.includes(:column, :assignee, comments: :user).reject { |i| done_column?(i.column) }

    waiting = open_issues.filter_map do |issue|
      last_comment = issue.comments.max_by(&:created_at)
      next unless last_comment
      next if issue.assignee_id.present? && last_comment.user_id == issue.assignee_id

      wait_hours = ((@now - last_comment.created_at) / 1.hour).round(1)
      next if wait_hours < @sla_hours

      {
        issue: issue,
        last_comment: last_comment,
        wait_hours: wait_hours
      }
    end.sort_by { |w| -w[:wait_hours] }

    {
      sla_hours: @sla_hours,
      waiting_count: waiting.size,
      waiting: waiting
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
