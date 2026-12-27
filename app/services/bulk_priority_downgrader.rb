class BulkPriorityDowngrader
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, stale_days: 21)
    @project = project
    @stale_days = stale_days.to_i.clamp(7, 180)
  end

  def call
    stale_high = @project.issues
                         .where(priority: "high")
                         .where("issues.updated_at < ?", @stale_days.days.ago)
                         .includes(:column)
                         .reject { |i| done_column?(i.column) }

    {
      stale_days: @stale_days,
      candidate_count: stale_high.size,
      candidates: stale_high
    }
  end

  def downgrade!(issue_ids:, actor:)
    issues = @project.issues.where(id: issue_ids).to_a
    issues.each do |issue|
      issue.update!(priority: "medium")
      issue.record_activity!(user: actor, action: "updated", metadata: { bulk_downgraded: "medium" })
    end
    issues.size
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
