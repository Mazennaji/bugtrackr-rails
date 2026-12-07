class Api::V1::WorklogsController < ApplicationController
  include TeamAuthorizable

  before_action :set_issue
  before_action :authorize_log_time!, only: [ :create ]

  def index
    logs = @issue.worklogs.includes(:user).recent
    total_minutes = logs.sum(:minutes)

    render json: {
      total_minutes: total_minutes,
      total_hours: (total_minutes / 60.0).round(2),
      worklogs: logs.map { |log| worklog_json(log) }
    }
  end

  def create
    log = @issue.worklogs.create!(
      user: current_user,
      minutes: params[:minutes],
      note: params[:note],
      logged_at: params[:logged_at]
    )
    render json: worklog_json(log), status: :created
  end

  def destroy
    log = @issue.worklogs.find(params[:id])
    can_moderate = %w[owner manager].include?(current_team_member(@team)&.role)
    unless log.user == current_user || can_moderate
      raise ExceptionHandler::ForbiddenError, "Not authorized to delete this worklog"
    end

    log.destroy
    render json: { message: "Worklog deleted" }
  end

  private

  def set_issue
    @team = current_user.teams.find(params[:team_id])
    project = @team.projects.find(params[:project_id])
    @issue = project.issues.find(params[:issue_id])
  end

  def authorize_log_time!
    authorize_team_role!("owner", "manager", "developer")
  end

  def worklog_json(log)
    {
      id: log.id,
      minutes: log.minutes,
      note: log.note,
      logged_at: log.logged_at,
      user: {
        id: log.user.id,
        name: log.user.name,
        email: log.user.email
      }
    }
  end
end
