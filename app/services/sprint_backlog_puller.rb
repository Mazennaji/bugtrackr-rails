class SprintBacklogPuller
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    active_sprint = @project.sprints.where(status: "active").order(created_at: :desc).first
    candidates = @project.issues
                         .where(sprint_id: nil, priority: %w[critical high])
                         .includes(:column)
                         .reject { |i| done_column?(i.column) }

    {
      active_sprint: active_sprint,
      candidate_count: candidates.size,
      candidates: candidates
    }
  end

  def pull!(issue_ids:, sprint:, actor:)
    return 0 unless sprint

    issues = @project.issues.where(id: issue_ids).to_a
    issues.each do |issue|
      issue.update!(sprint: sprint)
      issue.record_activity!(user: actor, action: "updated", metadata: { pulled_into_sprint: sprint.id })
    end
    issues.size
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
