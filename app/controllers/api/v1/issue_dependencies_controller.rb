class Api::V1::IssueDependenciesController < ApplicationController
  include TeamAuthorizable

  before_action :set_issue
  before_action :authorize_manage_dependencies!, only: [ :create, :destroy ]

  def index
    render json: {
      blocked_by: @issue.blockers.map { |i| summary_json(i) },
      blocking: @issue.blocking_issues.map { |i| summary_json(i) }
    }
  end

  def create
    blocker = @project.issues.find(params[:blocker_id])
    dependency = @issue.issue_dependencies.create!(blocker: blocker)
    render json: { id: dependency.id, issue_id: @issue.id, blocker: summary_json(blocker) }, status: :created
  end

  def destroy
    dependency = @issue.issue_dependencies.find_by!(blocker_id: params[:id])
    dependency.destroy
    render json: { message: "Dependency removed" }
  end

  private

  def set_issue
    @team = current_user.teams.find(params[:team_id])
    @project = @team.projects.find(params[:project_id])
    @issue = @project.issues.find(params[:issue_id])
  end

  def authorize_manage_dependencies!
    authorize_team_role!("owner", "manager", "developer")
  end

  def summary_json(issue)
    {
      id: issue.id,
      title: issue.title,
      priority: issue.priority,
      column_id: issue.column_id
    }
  end
end
