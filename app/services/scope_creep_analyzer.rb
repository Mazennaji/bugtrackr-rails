class ScopeCreepAnalyzer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, sprint: nil)
    @project = project
    @sprint = sprint || @project.sprints.where(status: "active").order(created_at: :desc).first || @project.sprints.order(created_at: :desc).first
  end

  def call
    return empty_result unless @sprint

    baseline_at = (@sprint.starts_at&.beginning_of_day || @sprint.created_at) + 1.day
    sprint_issues = @project.issues.where(sprint_id: @sprint.id).includes(:column, :assignee).order(created_at: :asc).to_a

    initial_scope = sprint_issues.select { |i| i.created_at <= baseline_at }
    added_mid_sprint = sprint_issues.select { |i| i.created_at > baseline_at }

    total = sprint_issues.size
    creep_pct = initial_scope.empty? ? (added_mid_sprint.any? ? 100.0 : 0.0) : ((added_mid_sprint.size.to_f / initial_scope.size) * 100).round(1)
    completed_count = sprint_issues.count { |i| done_column?(i.column) }

    {
      sprint: @sprint,
      baseline_at: baseline_at,
      total_issues: total,
      initial_count: initial_scope.size,
      added_count: added_mid_sprint.size,
      completed_count: completed_count,
      scope_creep_pct: creep_pct,
      added_issues: added_mid_sprint
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def empty_result
    {
      sprint: nil,
      baseline_at: nil,
      total_issues: 0,
      initial_count: 0,
      added_count: 0,
      completed_count: 0,
      scope_creep_pct: 0.0,
      added_issues: []
    }
  end
end
