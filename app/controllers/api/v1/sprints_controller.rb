class Api::V1::SprintsController < ApplicationController
  include TeamAuthorizable

  before_action :set_project
  before_action :set_sprint, only: [ :show, :update, :destroy, :start, :complete ]
  before_action :authorize_manage_sprints!, only: [ :create, :update, :destroy, :start, :complete ]

  def index
    render json: @project.sprints.order(created_at: :desc).map { |s| sprint_json(s) }
  end

  def show
    render json: sprint_json(@sprint).merge(issues: @sprint.issues)
  end

  def create
    sprint = @project.sprints.create!(sprint_params)
    render json: sprint_json(sprint), status: :created
  end

  def update
    @sprint.update!(sprint_params)
    render json: sprint_json(@sprint)
  end

  def start
    @sprint.start!
    render json: sprint_json(@sprint)
  end

  def complete
    @sprint.complete!
    render json: sprint_json(@sprint)
  end

  def destroy
    @sprint.destroy
    render json: { message: "Sprint deleted" }
  end

  private

  def set_project
    @team = current_user.teams.find(params[:team_id])
    @project = @team.projects.find(params[:project_id])
  end

  def set_sprint
    @sprint = @project.sprints.find(params[:id])
  end

  def authorize_manage_sprints!
    authorize_team_role!("owner", "manager")
  end

  def sprint_params
    params.permit(:name, :goal, :status, :starts_at, :ends_at)
  end

  def sprint_json(sprint)
    {
      id: sprint.id,
      project_id: sprint.project_id,
      name: sprint.name,
      goal: sprint.goal,
      status: sprint.status,
      starts_at: sprint.starts_at,
      ends_at: sprint.ends_at,
      progress: sprint.progress,
      created_at: sprint.created_at
    }
  end
end
