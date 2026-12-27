class OrphanedWorkFinder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    orphans = @project.issues
                      .where(sprint_id: nil, assignee_id: nil, due_date: nil)
                      .includes(:column, :labels)
                      .reject { |i| done_column?(i.column) || i.labels.any? }

    active_sprint = @project.sprints.where(status: "active").order(created_at: :desc).first

    {
      orphan_count: orphans.size,
      active_sprint: active_sprint,
      orphans: orphans
    }
  end

  def assign_to_active_sprint!(issue, actor:)
    active_sprint = @project.sprints.where(status: "active").order(created_at: :desc).first
    return false unless active_sprint

    issue.update!(sprint: active_sprint, assignee: actor)
    issue.record_activity!(user: actor, action: "assigned", metadata: { orphan_triaged_to_sprint: active_sprint.id })
    true
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
