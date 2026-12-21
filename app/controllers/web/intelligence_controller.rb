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

  QUERY_PRESETS = [
    { label: "Urgent Open", q: "is:open priority:critical,high sort:priority" },
    { label: "My Open Queue", q: "is:open assignee:me sort:due" },
    { label: "Overdue Items", q: "is:overdue sort:due" },
    { label: "Unassigned Work", q: "is:open is:unassigned" },
    { label: "Blocked Tasks", q: "is:open is:blocked" },
    { label: "With Checklists", q: "is:open has:subtasks" }
  ].freeze

  def query_console
    return unless current_project

    @presets = QUERY_PRESETS
    @raw_query = params.key?(:q) ? params[:q].to_s : "is:open sort:priority"
    @result = IssueQueryParser.new(
      project: current_project,
      current_user: current_user,
      query_string: @raw_query
    ).call
  end

  def export_query_csv
    return redirect_to web_query_console_path, alert: "Select a project first." unless current_project

    raw_query = params[:q].to_s
    parsed = IssueQueryParser.new(
      project: current_project,
      current_user: current_user,
      query_string: raw_query
    ).call

    headers = %w[id title stage priority assignee sprint labels due_date]
    rows = parsed[:issues].map do |i|
      [
        i.id,
        i.title,
        i.column.name,
        i.priority,
        i.assignee&.name || "Unassigned",
        i.sprint&.name,
        i.labels.map(&:name).join("|"),
        i.due_date&.iso8601
      ]
    end
    csv_data = CsvBuilder.generate(headers: headers, rows: rows)
    send_data csv_data, filename: "project-#{current_project.id}-query-results.csv", type: "text/csv; charset=utf-8"
  end

  def dependency_graph
    return unless current_project

    @project_issues = current_project.issues.reorder(:id).to_a
    @graph = DependencyGraphRenderer.new(project: current_project).call
  end

  def link_dependency
    return redirect_to web_dependency_graph_path, alert: "Select a project first." unless current_project

    blocker = current_project.issues.find(params[:blocker_id])
    dependent = current_project.issues.find(params[:issue_id])
    dependent.issue_dependencies.create!(blocker: blocker)
    redirect_to web_dependency_graph_path, notice: "Linked Issue ##{blocker.id} as a blocker of ##{dependent.id}."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_dependency_graph_path, alert: e.message
  end

  def hygiene
    return unless current_project

    @hygiene = WorkflowHygieneEngine.new(project: current_project, team: current_team).call
  end

  def fix_hygiene_rule
    return redirect_to web_hygiene_path, alert: "Select a project first." unless current_project

    fixed = WorkflowHygieneEngine.new(project: current_project, team: current_team)
                                 .auto_fix!(params[:rule_key], actor: current_user)
    redirect_to web_hygiene_path, notice: "Auto-remediated #{fixed} policy violation(s)."
  end

  def cfd
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 30) : 14
    @cfd = CumulativeFlowCalculator.new(project: current_project, days_window: @days).call
  end
end
