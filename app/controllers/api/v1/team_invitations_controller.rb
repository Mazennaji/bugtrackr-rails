class Api::V1::TeamInvitationsController < ApplicationController
  include TeamAuthorizable

  before_action :set_team, except: [ :accept ]
  before_action :authorize_manage_invitations!, except: [ :accept ]

  def index
    render json: @team.team_invitations.pending.order(created_at: :desc)
  end

  def create
    role = params[:role] || "developer"
    authorize_team_role!("owner") if role.to_s == "owner"

    invitation = @team.team_invitations.create!(
      invited_by: current_user,
      email: params[:email],
      role: role
    )
    render json: invitation, status: :created
  end

  def destroy
    invitation = @team.team_invitations.find(params[:id])
    invitation.destroy
    render json: { message: "Invitation revoked" }
  end

  def accept
    invitation = TeamInvitation.find_by!(token: params[:token])
    invitation.accept!(current_user)
    render json: { message: "Joined team #{invitation.team.name}", team_id: invitation.team_id }
  end

  private

  def set_team
    @team = current_user.teams.find(params[:team_id])
  end

  def authorize_manage_invitations!
    authorize_team_role!("owner", "manager")
  end
end
