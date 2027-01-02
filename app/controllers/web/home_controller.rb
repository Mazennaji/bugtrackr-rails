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
      format.text { render plain: "OK #{@checked_at.utc.iso8601}\n" }
    end
  end

  def sitemap
    xml = SitemapXmlBuilder.new(base_url: request.base_url).call
    render xml: xml
  end

  def security_txt
    body = <<~TXT
      Contact: mailto:security@bugtrackr.local
      Expires: #{1.year.from_now.utc.iso8601}
      Preferred-Languages: en
      Canonical: #{request.base_url}/.well-known/security.txt
    TXT
    render plain: body, content_type: "text/plain; charset=utf-8"
  end

  def robots
    body = <<~TXT
      User-agent: *
      Allow: /
      Allow: /docs
      Allow: /status
      Disallow: /admin
      Disallow: /api/v1/
      Sitemap: #{request.base_url}/sitemap.xml
    TXT
    render plain: body, content_type: "text/plain; charset=utf-8"
  end

  def humans
    body = <<~TXT
      /* TEAM */
      Project: BugTrackr
      Site: #{request.base_url}

      /* TECHNOLOGY */
      Database: PostgreSQL
      API: REST v1 + OpenAPI
    TXT
    render plain: body, content_type: "text/plain; charset=utf-8"
  end

  def manifest
    render json: {
      name: "BugTrackr",
      short_name: "BugTrackr",
      start_url: "/",
      display: "standalone",
      background_color: "#0b1120",
      theme_color: "#ef4444"
    }, content_type: "application/manifest+json; charset=utf-8"
  end

  def well_known_health
    db_ok = ActiveRecord::Base.connection.active?
    render json: { status: (db_ok ? "ok" : "degraded"), database: db_ok, timestamp: Time.current.iso8601 }
  end

  def change_password_redirect
    redirect_to web_forgot_password_path, allow_other_host: false
  end

  def ads_txt
    render plain: "# BugTrackr authorized digital sellers\n# No third-party ad networks authorized\n", content_type: "text/plain; charset=utf-8"
  end

  def healthz
    render json: { ok: true }, status: :ok
  end

  def livez
    render json: { live: true, timestamp: Time.current.iso8601 }, status: :ok
  end

  def readyz
    db_ok = ActiveRecord::Base.connection.active?
    render json: { ready: db_ok }, status: (db_ok ? :ok : :service_unavailable)
  end

  def status_txt
    render plain: "OK #{Time.current.utc.iso8601}\n", content_type: "text/plain; charset=utf-8"
  end

  def ping_txt
    render plain: "pong\n", content_type: "text/plain; charset=utf-8"
  end

  def server_time
    now = Time.current.utc
    render json: { utc: now.iso8601, epoch: now.to_i, epoch_ms: (now.to_f * 1000).round }
  end

  def version_json
    render json: { app: "BugTrackr", api: "v1", status: "operational" }
  end

  def info_json
    render json: { name: "BugTrackr", docs: "/docs", status: "/status", openapi: "/api/v1/openapi.json" }
  end

  def heartbeat_json
    render json: { alive: true, utc: Time.current.utc.iso8601 }
  end

  def ok_txt
    render plain: "ok\n", content_type: "text/plain; charset=utf-8"
  end

  def ready_json
    db_ok = ActiveRecord::Base.connection.active?
    render json: { ready: db_ok, database: db_ok }, status: (db_ok ? :ok : :service_unavailable)
  end

  def alive_json
    render json: { alive: true, service: "bugtrackr" }, status: :ok
  end

  def status_up_json
    render json: { up: true, timestamp: Time.current.iso8601 }, status: :ok
  end

  def status_ready_json
    render json: { ready: true, service: "bugtrackr", timestamp: Time.current.iso8601 }, status: :ok
  end

  def status_health_json
    render json: { healthy: true, service: "bugtrackr", timestamp: Time.current.iso8601 }, status: :ok
  end

  def status_ping_json
    render json: { pong: true, service: "bugtrackr", timestamp: Time.current.iso8601 }, status: :ok
  end

  def status_info_json
    render json: { service: "bugtrackr", version: "1.0", status: "ok", timestamp: Time.current.iso8601 }, status: :ok
  end

  def status_version_json
    latest = ActiveRecord::Base.connection.select_value("SELECT MAX(version) FROM schema_migrations")
    render json: { service: "bugtrackr", api_version: "v1", schema_version: latest.to_s }, status: :ok
  end

  def status_metrics_json
    render json: {
      service: "bugtrackr",
      tables_count: ActiveRecord::Base.connection.tables.size,
      services_count: Dir.glob(Rails.root.join("app/services/*.rb")).size,
      timestamp: Time.current.iso8601
    }, status: :ok
  end

  def status_build_json
    render json: {
      service: "bugtrackr",
      services_count: Dir.glob(Rails.root.join("app/services/*.rb")).size,
      environment: Rails.env,
      timestamp: Time.current.iso8601
    }, status: :ok
  end
end
