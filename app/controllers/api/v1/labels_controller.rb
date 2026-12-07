class Api::V1::LabelsController < ApplicationController
  include TeamAuthorizable

  before_action :set_project
  before_action :set_label, only: [ :update, :destroy ]
  before_action :authorize_manage_labels!, only: [ :create, :update, :destroy ]

  def index
    render json: @project.labels.order(:name)
  end

  def create
    label = @project.labels.create!(label_params)
    render json: label, status: :created
  end

  def update
    @label.update!(label_params)
    render json: @label
  end

  def destroy
    @label.destroy
    render json: { message: "Label deleted" }
  end

  private

  def set_project
    @team = current_user.teams.find(params[:team_id])
    @project = @team.projects.find(params[:project_id])
  end

  def set_label
    @label = @project.labels.find(params[:id])
  end

  def authorize_manage_labels!
    authorize_team_role!("owner", "manager")
  end

  def label_params
    params.permit(:name, :color)
  end
end
