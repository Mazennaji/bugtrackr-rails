class Api::V1::ActivitiesController < ApplicationController
  before_action :set_issue

  def index
    activities = @issue.activities.includes(:user).recent
    render json: activities.map { |activity| activity_json(activity) }
  end

  private

  def set_issue
    team = current_user.teams.find(params[:team_id])
    project = team.projects.find(params[:project_id])
    @issue = project.issues.find(params[:issue_id])
  end

  def activity_json(activity)
    {
      id: activity.id,
      action: activity.action,
      metadata: activity.metadata,
      user: {
        id: activity.user.id,
        name: activity.user.name,
        email: activity.user.email
      },
      created_at: activity.created_at
    }
  end
end
