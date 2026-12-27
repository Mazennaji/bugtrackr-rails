class MentionTrackerService
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i
  MENTION_PATTERN = /@([a-zA-Z0-9._-]+)/

  def initialize(project:, days_window: 14)
    @project = project
    @days_window = days_window.to_i.clamp(1, 90)
  end

  def call
    since = @days_window.days.ago
    open_issues = @project.issues.includes(:column, comments: :user).where("issues.updated_at >= ?", since).reject { |i| done_column?(i.column) }

    mentions = []
    open_issues.each do |issue|
      issue.comments.each do |comment|
        handles = comment.body.to_s.scan(MENTION_PATTERN).flatten.uniq
        next if handles.empty?

        mentions << {
          issue: issue,
          comment: comment,
          handles: handles
        }
      end
    end

    {
      days_window: @days_window,
      mention_count: mentions.size,
      mentions: mentions
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
