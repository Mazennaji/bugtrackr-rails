class Web::WorkflowsController < Web::BaseController
  def swimlanes
    return unless current_project

    @group_by = %w[assignee priority sprint].include?(params[:group_by]) ? params[:group_by] : "assignee"
    @columns = current_project.columns.order(:position).to_a
    issues = current_project.issues.includes(:column, :assignee, :sprint, :labels).by_severity.to_a

    @lanes = case @group_by
    when "priority"
      Issue::PRIORITIES.reverse.map do |prio|
        { title: "#{prio.capitalize} Priority", badge: prio, issues: issues.select { |i| i.priority == prio } }
      end
    when "sprint"
      sprint_lanes = current_project.sprints.order(created_at: :desc).map do |sp|
        { title: sp.name, badge: sp.status, issues: issues.select { |i| i.sprint_id == sp.id } }
      end
      sprint_lanes + [ { title: "Unscheduled Backlog", badge: "backlog", issues: issues.select { |i| i.sprint_id.nil? } } ]
    else
      members = current_team ? current_team.users.order(:name).to_a : []
      member_lanes = members.map do |u|
        { title: u.name, badge: "member", issues: issues.select { |i| i.assignee_id == u.id } }
      end
      member_lanes + [ { title: "Unassigned", badge: "unassigned", issues: issues.select { |i| i.assignee_id.nil? } } ]
    end
  end

  def backlog
    return unless current_project

    @columns = current_project.columns.order(:position)
    @sprints = current_project.sprints.where.not(status: "completed").order(created_at: :desc)
    @active_sprint = @sprints.find { |s| s.status == "active" }
    @team_users = current_team ? current_team.users.order(:name) : []
    @backlog_issues = current_project.issues.where(sprint_id: nil).includes(:column, :assignee, :labels).by_severity
  end

  def groom_issue
    return redirect_to web_backlog_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    attrs = {}
    attrs[:priority] = params[:priority] if Issue::PRIORITIES.include?(params[:priority])
    if params.key?(:assignee_id)
      attrs[:assignee_id] = params[:assignee_id].present? ? current_team.users.find(params[:assignee_id]).id : nil
    end
    if params.key?(:sprint_id)
      attrs[:sprint_id] = params[:sprint_id].present? ? current_project.sprints.find(params[:sprint_id]).id : nil
    end
    issue.update!(attrs)
    issue.record_activity!(user: current_user, action: "updated", metadata: { groomed: true })
    redirect_to web_backlog_path, notice: "Refined Issue ##{issue.id}."
  end
end
