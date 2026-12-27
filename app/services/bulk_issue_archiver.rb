class BulkIssueArchiver
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, stale_days: 30)
    @project = project
    @stale_days = stale_days.to_i.clamp(7, 365)
  end

  def call
    candidates = @project.issues
                         .includes(:column)
                         .where(priority: [ "low", nil ])
                         .where("issues.updated_at < ?", @stale_days.days.ago)
                         .reject { |i| done_column?(i.column) }
                         .sort_by(&:updated_at)

    {
      stale_days: @stale_days,
      candidate_count: candidates.size,
      candidates: candidates
    }
  end

  def archive_selected!(issue_ids:, actor:)
    done_col = @project.columns.find { |c| done_column?(c) }
    return 0 unless done_col

    issues = @project.issues.where(id: issue_ids).to_a
    issues.each do |issue|
      issue.update!(column: done_col)
      issue.record_activity!(user: actor, action: "moved", metadata: { bulk_archived: true, to: done_col.name })
    end
    issues.size
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
