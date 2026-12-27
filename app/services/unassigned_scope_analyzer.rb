class UnassignedScopeAnalyzer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.where(status: %w[active planned]).includes(issues: :column).order(created_at: :desc).to_a
    rows = sprints.map do |sprint|
      open_in_sprint = sprint.issues.reject { |i| done_column?(i.column) }
      unassigned = open_in_sprint.count { |i| i.assignee_id.nil? }
      pct = open_in_sprint.empty? ? 0.0 : ((unassigned.to_f / open_in_sprint.size) * 100).round(1)
      {
        sprint: sprint,
        open_count: open_in_sprint.size,
        unassigned_count: unassigned,
        unassigned_pct: pct
      }
    end

    {
      sprint_count: rows.size,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
