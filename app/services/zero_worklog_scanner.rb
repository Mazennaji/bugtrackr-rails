class ZeroWorklogScanner
  def initialize(project:)
    @project = project
  end

  def call
    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    assigned_open = @project.issues.where.not(column_id: done_col_id).where.not(assignee_id: nil).includes(:worklogs, :assignee).to_a

    missing = assigned_open.select { |i| i.worklogs.empty? }
    { issues: missing, count: missing.size, total_assigned_open: assigned_open.size }
  end
end
