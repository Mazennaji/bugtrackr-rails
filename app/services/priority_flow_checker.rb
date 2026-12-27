class PriorityFlowChecker
  def initialize(project:)
    @project = project
  end

  def call
    first_col = @project.columns.order(:position).first
    return empty_result unless first_col

    stalled_urgent = first_col.issues.where(priority: %w[critical high]).order(created_at: :asc).to_a

    {
      first_column_name: first_col.name,
      stalled_count: stalled_urgent.size,
      stalled_issues: stalled_urgent
    }
  end

  private

  def empty_result
    { first_column_name: "N/A", stalled_count: 0, stalled_issues: [] }
  end
end
