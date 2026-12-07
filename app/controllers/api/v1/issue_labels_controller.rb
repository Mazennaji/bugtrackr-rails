class Api::V1::IssueLabelsController < ApplicationController
  include TeamAuthorizable

  before_action :set_issue
  before_action :authorize_tag_issues!, only: [ :create, :destroy ]

  def index
    render json: @issue.labels.order(:name)
  end

  def create
    label = @project.labels.find(params[:label_id])
    @issue.issue_labels.create!(label: label)
    render json: @issue.labels.order(:name), status: :created
  end

  def destroy
    issue_label = @issue.issue_labels.find_by!(label_id: params[:id])
    issue_label.destroy
    render json: { message: "Label removed from issue" }
  end

  private

  def set_issue
    @team = current_user.teams.find(params[:team_id])
    @project = @team.projects.find(params[:project_id])
    @issue = @project.issues.find(params[:issue_id])
  end

  def authorize_tag_issues!
    authorize_team_role!("owner", "manager", "developer")
  end
end
