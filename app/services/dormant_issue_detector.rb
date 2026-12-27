class DormantIssueDetector
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, stale_days: 14)
    @project = project
    @stale_days = stale_days.to_i.clamp(3, 180)
  end

  def call
    cutoff = @stale_days.days.ago
    dormant = @project.issues
                      .includes(:column, :assignee)
                      .where("issues.updated_at < ?", cutoff)
                      .reject { |i| done_column?(i.column) }
                      .sort_by(&:updated_at)

    entries = dormant.map do |issue|
      idle_days = ((Time.current - issue.updated_at) / 1.day).round(1)
      {
        issue: issue,
        idle_days: idle_days
      }
    end

    {
      stale_days: @stale_days,
      dormant_count: entries.size,
      entries: entries
    }
  end

  def nudge!(issue, actor:)
    issue.comments.create!(user: actor, body: "Dormancy Check: Any status update or blocker on this issue?")
    issue.record_activity!(user: actor, action: "commented", metadata: { dormancy_nudge: true })
    issue.touch
  end

  def archive!(issue, actor:)
    done_col = @project.columns.find { |c| done_column?(c) }
    return false unless done_col

    issue.update!(column: done_col)
    issue.record_activity!(user: actor, action: "moved", metadata: { dormant_archived: true, to: done_col.name })
    true
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
