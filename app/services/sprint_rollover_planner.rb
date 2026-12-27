class SprintRolloverPlanner
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, source_sprint: nil)
    @project = project
    @source_sprint = source_sprint || @project.sprints.where(status: %w[active completed]).order(created_at: :desc).first
  end

  def call
    sprints = @project.sprints.order(created_at: :desc).to_a
    target_sprints = sprints.reject { |s| s.id == @source_sprint&.id || s.status == "completed" }

    incomplete_issues = if @source_sprint
                          @project.issues.where(sprint_id: @source_sprint.id)
                                  .includes(:column, :assignee)
                                  .reject { |i| done_column?(i.column) }
    else
                          []
    end

    {
      source_sprint: @source_sprint,
      sprints: sprints,
      target_sprints: target_sprints,
      incomplete_count: incomplete_issues.size,
      incomplete_issues: incomplete_issues
    }
  end

  def rollover!(issue_ids:, target_sprint:, actor:)
    issues = @project.issues.where(id: issue_ids).to_a
    moved = 0
    issues.each do |issue|
      issue.update!(sprint: target_sprint)
      issue.record_activity!(
        user: actor,
        action: "updated",
        metadata: { sprint_rollover: true, to_sprint_id: target_sprint&.id }
      )
      moved += 1
    end
    moved
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
