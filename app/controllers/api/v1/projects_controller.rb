class Api::V1::ProjectsController < ApplicationController
  include TeamAuthorizable

  before_action :set_team
  before_action :set_project, only: [ :show, :update, :destroy, :board ]
  before_action :authorize_manage_projects!, only: [ :create, :update, :destroy ]

  def index
    render json: @team.projects
  end

  def show
    render json: @project
  end

  def create
    project = ActiveRecord::Base.transaction do
      new_project = @team.projects.create!(project_params)
      [ "To Do", "In Progress", "Done" ].each_with_index do |col_name, idx|
        new_project.columns.create!(name: col_name, position: idx + 1)
      end
      new_project
    end
    render json: project, status: :created
  end

  def update
    @project.update!(project_params)
    render json: @project
  end

  def destroy
    @project.destroy
    render json: { message: "Project deleted" }
  end

  def board
    columns = @project.columns.includes(:issues)
    render json: columns.as_json(include: :issues)
  end

  private

  def set_team
    @team = current_user.teams.find(params[:team_id])
  end

  def set_project
    @project = @team.projects.find(params[:id])
  end

  def authorize_manage_projects!
    authorize_team_role!("owner", "manager")
  end

  def project_params
    params.permit(:name, :description)
  end
end
