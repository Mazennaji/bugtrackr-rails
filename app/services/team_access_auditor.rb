class TeamAccessAuditor
  def initialize(team:)
    @team = team
  end

  def call
    return empty_result unless @team

    members = @team.team_members.includes(:user).order(:role).to_a
    pending_invites = @team.team_invitations.where(accepted_at: nil).order(created_at: :desc).to_a

    by_role = TeamMember::ROLES.index_with { |role| members.count { |m| m.role == role } }

    {
      member_count: members.size,
      pending_invite_count: pending_invites.size,
      by_role: by_role,
      members: members,
      pending_invites: pending_invites
    }
  end

  private

  def empty_result
    { member_count: 0, pending_invite_count: 0, by_role: {}, members: [], pending_invites: [] }
  end
end
