class MilestoneSnapshotBuilder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.includes(issues: :column).order(created_at: :desc).to_a
    snapshots = sprints.map do |sprint|
      done = sprint.issues.count { |i| done_column?(i.column) }
      open_list = sprint.issues.reject { |i| done_column?(i.column) }
      critical_open = open_list.count { |i| i.priority == "critical" }
      {
        sprint: sprint,
        done_count: done,
        remaining_count: open_list.size,
        critical_open: critical_open
      }
    end

    {
      sprint_count: snapshots.size,
      snapshots: snapshots
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
