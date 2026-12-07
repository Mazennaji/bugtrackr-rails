class Web::BaseController < ActionController::Base
  layout "web"

  before_action :require_login!
  before_action :load_sidebar_context

  helper_method :current_user, :current_team, :current_project

  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def require_login!
    if current_user.nil?
      redirect_to web_login_path, alert: "Please sign in to continue."
    elsif current_user.banned?
      reset_session
      redirect_to web_login_path, alert: "Your account has been banned."
    end
  end

  def load_sidebar_context
    return unless current_user

    @teams = current_user.teams.order(:name)
    session[:team_id] = params[:team_id].to_i if params[:team_id].present?
    @current_team = @teams.find_by(id: session[:team_id]) || @teams.first
    session[:team_id] = @current_team&.id

    @projects = @current_team ? @current_team.projects.order(:name) : Project.none
    session[:project_id] = params[:project_id].to_i if params[:project_id].present?
    @current_project = @projects.find_by(id: session[:project_id]) || @projects.first
    session[:project_id] = @current_project&.id

    @unread_count = current_user.notifications.unread.count
  end

  def current_team
    @current_team
  end

  def current_project
    @current_project
  end
end
