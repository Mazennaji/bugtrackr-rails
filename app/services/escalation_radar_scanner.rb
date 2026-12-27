class EscalationRadarScanner
  URGENCY_PATTERN = /\b(urgent|blocked|outage|regression|p0|hotfix|broken|asap|critical)\b/i
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, days_window: 14)
    @project = project
    @days_window = days_window.to_i.clamp(1, 90)
  end

  def call
    issues = @project.issues
                     .includes(:column, :assignee, comments: :user)
                     .where("issues.updated_at >= ?", @days_window.days.ago)
                     .reject { |i| done_column?(i.column) || i.priority == "critical" }

    signals = []
    issues.each do |issue|
      matching_comments = issue.comments.select { |c| c.body.to_s.match?(URGENCY_PATTERN) }
      next if matching_comments.empty?

      latest = matching_comments.max_by(&:created_at)
      keywords = latest.body.to_s.scan(URGENCY_PATTERN).flatten.map(&:downcase).uniq
      signals << {
        issue: issue,
        latest_comment: latest,
        match_count: matching_comments.size,
        keywords: keywords
      }
    end

    signals.sort_by! { |s| -s[:latest_comment].created_at.to_i }

    {
      days_window: @days_window,
      signal_count: signals.size,
      signals: signals
    }
  end

  def bump_to_critical!(issue, actor:)
    previous = issue.priority.presence || "medium"
    issue.update!(priority: "critical")
    issue.record_activity!(user: actor, action: "updated", metadata: { escalation_radar_bumped: true, from: previous, to: "critical" })
    issue
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
