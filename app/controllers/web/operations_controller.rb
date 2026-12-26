class Web::OperationsController < Web::BaseController
  def cycle_time
    return unless current_project

    @cycle = CycleTimeAnalyzer.new(project: current_project).call
  end

  def incidents
    return unless current_project

    @team_users = current_team ? current_team.users.order(:name).to_a : []
    @war_room = IncidentCommander.new(project: current_project, team: current_team).call
  end

  def declare_incident
    return redirect_to web_incidents_path, alert: "Select a project first." unless current_project
    return redirect_to web_incidents_path, alert: "Incident title is required." if params[:title].to_s.strip.blank?

    lead = if params[:lead_id].present? && current_team
      current_team.users.find_by(id: params[:lead_id])
    end

    incident = IncidentCommander.new(project: current_project, team: current_team).declare!(
      title: params[:title],
      summary: params[:summary],
      lead_user: lead || current_user,
      actor: current_user
    )
    redirect_to web_issue_path(incident), notice: "Declared Critical Incident ##{incident.id} with response checklist!"
  rescue ActiveRecord::RecordInvalid, ArgumentError => e
    redirect_to web_incidents_path, alert: e.message
  end

  def feeds
    return unless current_project

    @kind = %w[all issues comments activities].include?(params[:kind]) ? params[:kind] : "all"
    @feed = AtomFeedBuilder.new(
      project: current_project,
      base_url: request.base_url,
      kind: @kind
    ).call
  end

  def atom_feed
    return redirect_to web_feeds_path, alert: "Select a project first." unless current_project

    feed = AtomFeedBuilder.new(
      project: current_project,
      base_url: request.base_url,
      kind: params[:kind]
    ).call

    send_data feed[:xml],
              filename: "#{current_project.name.parameterize.presence || 'project'}-feed.atom",
              type: "application/atom+xml; charset=utf-8",
              disposition: "inline"
  end

  def playbooks
    return unless current_project

    @playbooks = PlaybookLauncher.new(project: current_project).catalog
    @open_sprints = current_project.sprints.where.not(status: "completed").order(created_at: :desc).to_a
  end

  def launch_playbook
    return redirect_to web_playbooks_path, alert: "Select a project first." unless current_project

    target_sprint = params[:sprint_id].present? ? current_project.sprints.find_by(id: params[:sprint_id]) : nil
    created = PlaybookLauncher.new(project: current_project).launch!(
      playbook_key: params[:playbook_key],
      actor: current_user,
      prefix: params[:prefix],
      sprint: target_sprint
    )
    redirect_to web_dependency_graph_path,
                notice: "Launched #{created.size} linked playbook issues with checklists and dependencies!"
  rescue ActiveRecord::RecordInvalid, ArgumentError => e
    redirect_to web_playbooks_path, alert: e.message
  end

  def my_review
    @days = params[:days].present? ? params[:days].to_i.clamp(7, 180) : 30
    @review = PersonalReviewCompiler.new(user: current_user, days_window: @days).call
  end

  def download_my_review
    days = params[:days].present? ? params[:days].to_i.clamp(7, 180) : 30
    review = PersonalReviewCompiler.new(user: current_user, days_window: days).call
    send_data review[:markdown],
              filename: "impact-review-#{days}d-#{Date.current.iso8601}.md",
              type: "text/markdown; charset=utf-8"
  end

  def benchmarks
    return unless current_team

    @benchmarks = ProjectBenchmarker.new(team: current_team).call
  end

  def gantt
    return unless current_project

    @horizon = params[:days].present? ? params[:days].to_i.clamp(14, 90) : 28
    @gantt = GanttTimelineBuilder.new(project: current_project, horizon_days: @horizon).call
  end

  def decisions
    return unless current_project

    @query = params[:q].to_s.strip
    @project_issues = current_project.issues.reorder(id: :desc).limit(100).to_a
    @decision_log = DecisionLogExtractor.new(project: current_project, query: @query).call
  end

  def record_decision
    return redirect_to web_decisions_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:issue_id])
    DecisionLogExtractor.new(project: current_project).record!(
      issue: issue,
      author: current_user,
      summary: params[:summary],
      rationale: params[:rationale]
    )
    redirect_to web_decisions_path, notice: "Recorded engineering decision on Issue ##{issue.id}."
  rescue ActiveRecord::RecordInvalid, ArgumentError => e
    redirect_to web_decisions_path, alert: e.message
  end

  def download_decisions
    return redirect_to web_decisions_path, alert: "Select a project first." unless current_project

    log = DecisionLogExtractor.new(project: current_project, query: params[:q]).call
    send_data log[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-decisions-adr.md",
              type: "text/markdown; charset=utf-8"
  end

  def sprint_health
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :desc).to_a
    @sprint = if params[:sprint_id].present?
      @sprints.find { |s| s.id == params[:sprint_id].to_i }
    else
      @sprints.find { |s| s.status == "active" } || @sprints.first
    end
    return unless @sprint

    @health = SprintHealthInspector.new(project: current_project, sprint: @sprint).call
  end

  def grid_edit
    return unless current_project

    @columns = current_project.columns.order(:position).to_a
    @sprints = current_project.sprints.order(created_at: :desc).to_a
    @team_users = current_team ? current_team.users.order(:name).to_a : []
    @column_filter = params[:column_id].to_s.strip

    scope = current_project.issues.includes(:column, :assignee, :sprint).by_severity
    scope = scope.where(column_id: @column_filter.to_i) if @column_filter.present?
    @grid_issues = scope.limit(30).to_a
  end

  def save_grid_edit
    return redirect_to web_grid_edit_path, alert: "Select a project first." unless current_project

    permitted_rows = extract_permitted_grid_rows
    result = BatchGridUpdater.new(
      project: current_project,
      team: current_team,
      actor: current_user,
      rows_params: permitted_rows
    ).call
    redirect_to web_grid_edit_path(column_id: params[:column_filter]),
                notice: "Saved #{result[:updated_count]} modified issue(s) (#{result[:unchanged_count]} unchanged)."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_grid_edit_path, alert: e.message
  end

  def sprint_diff
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :desc).to_a
    return if @sprints.size < 2

    @left_sprint = params[:left_id].present? ? @sprints.find { |s| s.id == params[:left_id].to_i } : @sprints[1]
    @right_sprint = params[:right_id].present? ? @sprints.find { |s| s.id == params[:right_id].to_i } : @sprints[0]
    @left_sprint ||= @sprints.last
    @right_sprint ||= @sprints.first

    @diff = MilestoneComparator.new(
      project: current_project,
      sprint_a: @left_sprint,
      sprint_b: @right_sprint
    ).call
  end

  def stakeholder_brief
    return unless current_project

    @audience = StakeholderBriefBuilder::AUDIENCES.include?(params[:audience]) ? params[:audience] : "executive"
    @brief = StakeholderBriefBuilder.new(project: current_project, audience: @audience).call
  end

  def download_stakeholder_brief
    return redirect_to web_stakeholder_brief_path, alert: "Select a project first." unless current_project

    audience = StakeholderBriefBuilder::AUDIENCES.include?(params[:audience]) ? params[:audience] : "executive"
    brief = StakeholderBriefBuilder.new(project: current_project, audience: audience).call
    send_data brief[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-#{audience}-brief.md",
              type: "text/markdown; charset=utf-8"
  end

  private

  def extract_permitted_grid_rows
    raw = params[:rows]
    return {} unless raw.is_a?(ActionController::Parameters)

    raw.each_pair.each_with_object({}) do |(issue_id, row_params), acc|
      next unless row_params.is_a?(ActionController::Parameters)

      acc[issue_id] = row_params.permit(:title, :column_id, :priority, :assignee_id, :sprint_id, :due_date).to_h
    end
  end
end
