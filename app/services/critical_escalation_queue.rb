class CriticalEscalationQueue
  def initialize(project:)
    @project = project
  end

  def call
    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    candidates = @project.issues
                         .where.not(column_id: done_col_id)
                         .where(priority: "high")
                         .where("due_date < ?", Time.current)
                         .order(:due_date)
                         .to_a

    { candidates: candidates, count: candidates.size }
  end

  def promote!(issue, actor: nil)
    issue.update!(priority: "critical")
    if actor
      Activity.create!(issue: issue, user: actor, action: "updated", metadata: { field: "priority", to: "critical", source: "critical_escalation" })
    end
    issue
  end
end
