class IssueSplitterService
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    candidates = @project.issues
                         .includes(:column, :subtasks, :assignee)
                         .reject { |i| done_column?(i.column) }
                         .sort_by { |i| -i.subtasks.size }
                         .first(20)

    {
      candidate_count: candidates.size,
      candidates: candidates
    }
  end

  def spawn_companion!(source_issue, suffix:, actor:)
    label_suffix = suffix.to_s.strip.presence || "Follow-up"
    companion = source_issue.column.issues.create!(
      title: "[#{label_suffix}] #{source_issue.title}".truncate(140),
      description: "Companion issue split from ##{source_issue.id} (#{source_issue.title}).",
      priority: source_issue.priority || "medium",
      sprint: source_issue.sprint
    )
    companion.record_activity!(user: actor, action: "created", metadata: { split_from_issue_id: source_issue.id })
    companion
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
