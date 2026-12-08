class Web::HomeController < Web::BaseController
  layout "landing"

  skip_before_action :require_login!, :load_sidebar_context

  def index
    if current_user && request.path == "/" && params[:landing].blank?
      return redirect_to web_board_path(request.query_parameters)
    end

    @stats = {
      teams: Team.count,
      projects: Project.count,
      issues: Issue.count
    }
  end
end
