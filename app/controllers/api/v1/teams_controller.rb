class Api::V1::TeamsController < ApplicationController
  include TeamAuthorizable

  before_action :set_team, only: [ :show, :update, :destroy ]
  before_action :authorize_owner!, only: [ :update, :destroy ]

  def index
    teams = current_user.teams
    render json: teams
  end

  def show
    render json: @team
  end

  def create
    team = ActiveRecord::Base.transaction do
      new_team = Team.new(team_params)
      new_team.owner = current_user
      new_team.save!
      TeamMember.create!(team: new_team, user: current_user, role: "owner")
      new_team
    end

    render json: team, status: :created
  end

  def update
    @team.update!(team_params)
    render json: @team
  end

  def destroy
    @team.destroy
    render json: { message: "Team deleted" }
  end

  private

  def set_team
    @team = current_user.teams.find(params[:id])
  end

  def authorize_owner!
    authorize_team_role!("owner")
  end

  def team_params
    params.permit(:name)
  end
end
