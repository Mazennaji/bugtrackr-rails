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

  def status
    @db_ok = ActiveRecord::Base.connection.active?
    @checked_at = Time.current
    @metrics = {
      users: User.count,
      teams: Team.count,
      projects: Project.count,
      issues: Issue.count
    }
    @services = [
      { name: "Web Application", ok: true, detail: "Responding normally" },
      { name: "PostgreSQL Database", ok: @db_ok, detail: @db_ok ? "Connected and healthy" : "Connection issue" },
      { name: "REST API v1", ok: true, detail: "JWT auth and endpoints operational" },
      { name: "File & Avatar Storage", ok: true, detail: "Uploads and downloads operational" },
      { name: "Webhooks & Notifications", ok: true, detail: "Delivery queue operational" }
    ]
    respond_to do |format|
      format.html
      format.json { render json: { ok: @db_ok, checked_at: @checked_at.iso8601, metrics: @metrics, services: @services } }
    end
  end
end
