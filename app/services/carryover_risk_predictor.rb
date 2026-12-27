class CarryoverRiskPredictor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprint = @project.sprints.where(status: "active").order(created_at: :desc).first
    return empty_result unless sprint

    open_issues = @project.issues.where(sprint_id: sprint.id).includes(:column, :assignee, :subtasks).reject { |i| done_column?(i.column) }
    at_risk = open_issues.filter_map do |issue|
      reasons = []
      reasons << "Unassigned" if issue.assignee_id.nil?
      reasons << "Pending subtasks" if issue.subtasks.any? { |st| !st.completed }
      reasons << "Critical/High priority" if %w[critical high].include?(issue.priority)
      next if reasons.empty?

      { issue: issue, reasons: reasons, risk_score: reasons.size }
    end.sort_by { |e| -e[:risk_score] }

    {
      sprint: sprint,
      open_count: open_issues.size,
      at_risk_count: at_risk.size,
      at_risk: at_risk
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def empty_result
    { sprint: nil, open_count: 0, at_risk_count: 0, at_risk: [] }
  end
end
