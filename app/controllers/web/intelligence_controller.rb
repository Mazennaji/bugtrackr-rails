class Web::IntelligenceController < Web::BaseController
  def forecast
    return unless current_project

    @report = DeliveryForecaster.new(
      project: current_project,
      override_velocity: params[:velocity],
      extra_scope: params[:extra_scope],
      weeks_window: params[:weeks]
    ).call
  end

  def burndown
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :desc).to_a
    @sprint = if params[:sprint_id].present?
      @sprints.find { |s| s.id == params[:sprint_id].to_i }
    else
      @sprints.find { |s| s.status == "active" } || @sprints.first
    end

    return unless @sprint

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    @burndown = BurndownCalculator.new(sprint: @sprint, done_column_id: done_col_id).call
  end

  def auto_triage
    return unless current_project

    @triage_report = SmartTriageEngine.new(project: current_project, team: current_team).call
  end

  def apply_triage
    return redirect_to web_auto_triage_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    engine = SmartTriageEngine.new(project: current_project, team: current_team)
    if engine.apply_to_issue!(issue, actor: current_user)
      redirect_to web_auto_triage_path, notice: "Applied smart triage recommendation to Issue ##{issue.id}."
    else
      redirect_to web_auto_triage_path, alert: "Issue ##{issue.id} is already triaged."
    end
  end

  def apply_all_triage
    return redirect_to web_auto_triage_path, alert: "Select a project first." unless current_project

    count = SmartTriageEngine.new(project: current_project, team: current_team).apply_all!(actor: current_user)
    redirect_to web_auto_triage_path, notice: "Auto-triaged #{count} issues!"
  end

  def rebalance
    return unless current_project && current_team

    @plan = WorkloadRebalancer.new(project: current_project, team: current_team).call
  end

  def execute_transfer
    return redirect_to web_rebalance_path, alert: "Select a project first." unless current_project && current_team

    issue = current_project.issues.find(params[:id])
    target_user = current_team.users.find(params[:to_user_id])
    issue.update!(assignee: target_user)
    issue.record_activity!(user: current_user, action: "assigned", metadata: { assignee: target_user.name, rebalanced: true })
    redirect_to web_rebalance_path, notice: "Reassigned Issue ##{issue.id} to #{target_user.name}."
  end

  def apply_rebalance_plan
    return redirect_to web_rebalance_path, alert: "Select a project first." unless current_project && current_team

    moved = WorkloadRebalancer.new(project: current_project, team: current_team).apply_plan!(actor: current_user)
    redirect_to web_rebalance_path, notice: "Applied #{moved} workload rebalancing assignments!"
  end
end
