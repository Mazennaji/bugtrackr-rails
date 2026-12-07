class Api::V1::TeamMembersController < ApplicationController
  include TeamAuthorizable

  before_action :set_team
  before_action :authorize_manage_members!, only: [ :create, :update, :destroy ]

  def index
    render json: @team.team_members.includes(:user)
  end

  def create
    role = params[:role] || "developer"
    ensure_owner_for_owner_role!(role)

    user = User.find_by!(email: params[:email].to_s.downcase)
    member = TeamMember.create!(team: @team, user: user, role: role)
    render json: member, status: :created
  end

  def update
    member = @team.team_members.find(params[:id])
    ensure_owner_for_owner_role!(member.role)
    ensure_owner_for_owner_role!(params[:role])

    member.update!(role: params[:role])
    render json: member
  end

  def destroy
    member = @team.team_members.find(params[:id])
    if member.user_id == @team.owner_id
      raise ExceptionHandler::ForbiddenError, "Cannot remove the team owner"
    end

    ensure_owner_for_owner_role!(member.role)
    member.destroy
    render json: { message: "Member removed" }
  end

  private

  def set_team
    @team = current_user.teams.find(params[:team_id])
  end

  def authorize_manage_members!
    authorize_team_role!("owner", "manager")
  end

  def ensure_owner_for_owner_role!(role)
    return unless role.to_s == "owner"

    authorize_team_role!("owner")
  end
end
