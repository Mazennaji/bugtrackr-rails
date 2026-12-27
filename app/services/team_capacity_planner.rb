class TeamCapacityPlanner
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, team:, wip_limit: 5)
    @project = project
    @team = team
    @wip_limit = wip_limit.to_i.clamp(1, 25)
  end

  def call
    all_issues = @project.issues.includes(:column, :assignee, :sprint).to_a
    open_issues = all_issues.reject { |i| done_column?(i.column) }
    members = @team ? @team.users.order(:name).to_a : []

    completed_sprints = @project.sprints.where(status: "completed").order(created_at: :desc).limit(5).to_a
    sprint_history = completed_sprints.map do |sprint|
      sprint_issues = all_issues.select { |i| i.sprint_id == sprint.id }
      done_count = sprint_issues.count { |i| done_column?(i.column) }
      {
        sprint: sprint,
        total_issues: sprint_issues.size,
        completed_issues: done_count,
        completion_rate: sprint_issues.empty? ? 0 : ((done_count.to_f / sprint_issues.size) * 100).round(1)
      }
    end

    avg_velocity = if sprint_history.empty?
                     0.0
    else
                     (sprint_history.sum { |s| s[:completed_issues] }.to_f / sprint_history.size).round(1)
    end

    member_loads = members.map do |user|
      assigned = open_issues.select { |i| i.assignee_id == user.id }
      high_urgent = assigned.count { |i| %w[critical high].include?(i.priority) }
      overdue = assigned.count { |i| i.due_date.present? && i.due_date < Time.current }
      utilization = ((assigned.size.to_f / @wip_limit) * 100).round(1)
      status = if assigned.size > @wip_limit
                 :overloaded
      elsif assigned.size >= (@wip_limit * 0.8)
                 :near_capacity
      else
                 :available
      end

      {
        user: user,
        open_count: assigned.size,
        high_priority_count: high_urgent,
        overdue_count: overdue,
        utilization_pct: utilization,
        capacity_status: status
      }
    end.sort_by { |m| -m[:open_count] }

    unassigned_count = open_issues.count { |i| i.assignee_id.nil? }
    total_capacity = members.size * @wip_limit
    team_utilization = total_capacity.zero? ? 0.0 : ((open_issues.count { |i| i.assignee_id.present? }.to_f / total_capacity) * 100).round(1)

    {
      wip_limit: @wip_limit,
      total_open: open_issues.size,
      unassigned_count: unassigned_count,
      total_capacity: total_capacity,
      team_utilization_pct: team_utilization,
      avg_velocity: avg_velocity,
      sprint_history: sprint_history,
      member_loads: member_loads
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
