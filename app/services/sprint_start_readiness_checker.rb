class SprintStartReadinessChecker
  def initialize(project:)
    @project = project
  end

  def call
    planned = @project.sprints.where(status: "planned").includes(:issues).order(created_at: :desc).to_a
    rows = planned.map do |sprint|
      total = sprint.issues.size
      with_prio = sprint.issues.count { |i| i.priority.present? }
      with_owner = sprint.issues.count { |i| i.assignee_id.present? }
      ready = total.positive? && with_prio == total && (with_owner.to_f / total) >= 0.75
      {
        sprint: sprint,
        total_issues: total,
        prioritized_count: with_prio,
        assigned_count: with_owner,
        ready: ready
      }
    end

    {
      planned_count: rows.size,
      rows: rows
    }
  end
end
