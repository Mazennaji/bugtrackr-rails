class DiscussionHotspotAnalyzer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, min_comments: 3)
    @project = project
    @min_comments = min_comments.to_i.clamp(1, 50)
  end

  def call
    open_issues = @project.issues
                          .includes(:column, :assignee, comments: :user)
                          .reject { |i| done_column?(i.column) }

    hotspots = open_issues.filter_map do |issue|
      count = issue.comments.size
      next if count < @min_comments

      participants = issue.comments.filter_map(&:user).uniq(&:id)
      {
        issue: issue,
        comment_count: count,
        participant_count: participants.size,
        last_comment_at: issue.comments.max_by(&:created_at)&.created_at
      }
    end.sort_by { |h| -h[:comment_count] }

    {
      min_comments: @min_comments,
      hotspot_count: hotspots.size,
      hotspots: hotspots
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
