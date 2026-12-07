module TeamAuthorizable
  extend ActiveSupport::Concern

  private

  def current_team_member(team = @team)
    @current_team_members ||= {}
    @current_team_members[team.id] ||= team.team_members.find_by(user_id: current_user.id)
  end

  def authorize_team_role!(*allowed_roles, team: @team)
    member = current_team_member(team)
    allowed = allowed_roles.map(&:to_s)

    unless member && allowed.include?(member.role)
      raise ExceptionHandler::ForbiddenError, "Forbidden: requires role #{allowed.join(' or ')}"
    end
  end
end
