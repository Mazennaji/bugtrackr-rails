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
end
