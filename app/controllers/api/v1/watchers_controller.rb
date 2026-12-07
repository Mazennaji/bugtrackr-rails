class Api::V1::WatchersController < ApplicationController
  before_action :set_issue

  def index
    render json: @issue.watchers.map { |u| { id: u.id, name: u.name, email: u.email } }
  end

  def create
    watcher = @issue.issue_watchers.find_or_create_by!(user: current_user)
    render json: { id: watcher.id, issue_id: @issue.id, user_id: current_user.id }, status: :created
  end

  def destroy
    watcher = @issue.issue_watchers.find_by!(user: current_user)
    watcher.destroy
    render json: { message: "Stopped watching issue" }
  end

  private

  def set_issue
    team = current_user.teams.find(params[:team_id])
    project = team.projects.find(params[:project_id])
    @issue = project.issues.find(params[:issue_id])
  end
end
