class Api::V1::IssueTemplatesController < ApplicationController
  include TeamAuthorizable

  before_action :set_project
  before_action :set_template, only: [ :update, :destroy ]
  before_action :authorize_manage_templates!, only: [ :create, :update, :destroy ]

  def index
    render json: @project.issue_templates.order(:name)
  end

  def create
    template = @project.issue_templates.create!(template_params)
    render json: template, status: :created
  end

  def update
    @template.update!(template_params)
    render json: @template
  end

  def destroy
    @template.destroy
    render json: { message: "Issue template deleted" }
  end

  private

  def set_project
    @team = current_user.teams.find(params[:team_id])
    @project = @team.projects.find(params[:project_id])
  end

  def set_template
    @template = @project.issue_templates.find(params[:id])
  end

  def authorize_manage_templates!
    authorize_team_role!("owner", "manager")
  end

  def template_params
    params.permit(:name, :title_prefix, :description_template, :default_priority)
  end
end
