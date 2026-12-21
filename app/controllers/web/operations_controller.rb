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
end
