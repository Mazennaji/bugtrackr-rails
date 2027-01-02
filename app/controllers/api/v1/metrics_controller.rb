class Api::V1::MetricsController < ApplicationController
  skip_before_action :authenticate_user!, raise: false

  def show
    payload = {
      users_total: User.count,
      teams_total: Team.count,
      projects_total: Project.count,
      issues_total: Issue.count,
      webhooks_active_total: Webhook.where(active: true).count,
      worklogs_minutes_total: Worklog.sum(:minutes),
      timestamp: Time.current.iso8601
    }

    if params[:format].in?(%w[prometheus prom]) || request.path.end_with?(".prom")
      lines = [
        "# HELP bugtrackr_users_total Total registered users",
        "# TYPE bugtrackr_users_total gauge",
        "bugtrackr_users_total #{payload[:users_total]}",
        "# HELP bugtrackr_teams_total Total teams",
        "# TYPE bugtrackr_teams_total gauge",
        "bugtrackr_teams_total #{payload[:teams_total]}",
        "# HELP bugtrackr_projects_total Total projects",
        "# TYPE bugtrackr_projects_total gauge",
        "bugtrackr_projects_total #{payload[:projects_total]}",
        "# HELP bugtrackr_issues_total Total issues",
        "# TYPE bugtrackr_issues_total gauge",
        "bugtrackr_issues_total #{payload[:issues_total]}",
        "# HELP bugtrackr_webhooks_active_total Active webhooks",
        "# TYPE bugtrackr_webhooks_active_total gauge",
        "bugtrackr_webhooks_active_total #{payload[:webhooks_active_total]}",
        "# HELP bugtrackr_worklogs_minutes_total Logged worklog minutes",
        "# TYPE bugtrackr_worklogs_minutes_total counter",
        "bugtrackr_worklogs_minutes_total #{payload[:worklogs_minutes_total]}"
      ]
      render plain: "#{lines.join("\n")}\n", content_type: "text/plain; version=0.0.4; charset=utf-8"
    else
      render json: payload
    end
  end

  def openapi_json
    spec_path = Rails.root.join("swagger/v1/swagger.yaml")
    if File.exist?(spec_path)
      render json: YAML.safe_load_file(spec_path)
    else
      render json: { error: "OpenAPI spec not found" }, status: :not_found
    end
  end

  def ping
    render json: { pong: true, timestamp: Time.current.iso8601 }
  end

  def version
    render json: { app: "BugTrackr", api_version: "v1", timestamp: Time.current.iso8601 }
  end

  def ready
    db_ok = ActiveRecord::Base.connection.active?
    render json: { ready: db_ok, timestamp: Time.current.iso8601 }, status: (db_ok ? :ok : :service_unavailable)
  end

  def stats
    render json: {
      issues_by_priority: Issue.unscoped.group(:priority).count,
      comments_total: Comment.count,
      subtasks_total: Subtask.count,
      timestamp: Time.current.iso8601
    }
  end

  def uptime
    render json: { status: "up", server_time_utc: Time.current.utc.iso8601, epoch: Time.current.to_i }
  end

  def limits
    render json: {
      max_attachment_bytes: Issue::MAX_ATTACHMENT_SIZE,
      allowed_priorities: Issue::PRIORITIES,
      api_version: "v1"
    }
  end

  def schema_summary
    tables = ActiveRecord::Base.connection.tables.sort
    render json: {
      tables_count: tables.size,
      tables: tables
    }
  end

  def counts
    render json: {
      users: User.count,
      teams: Team.count,
      projects: Project.count,
      issues: Issue.count,
      comments: Comment.count,
      worklogs: Worklog.count
    }
  end

  def echo_headers
    render json: {
      method: request.request_method,
      path: request.path,
      content_type: request.content_type,
      user_agent: request.user_agent
    }
  end

  def endpoints
    render json: {
      endpoints: %w[
        /api/v1/health
        /api/v1/ping
        /api/v1/ready
        /api/v1/version
        /api/v1/uptime
        /api/v1/limits
        /api/v1/counts
        /api/v1/stats
        /api/v1/schema
        /api/v1/metrics
        /api/v1/metrics.prom
        /api/v1/openapi.json
      ]
    }
  end

  def diagnostics
    conn = ActiveRecord::Base.connection
    render json: {
      database_connected: conn.active?,
      tables_count: conn.tables.size,
      issues_count: Issue.count,
      timestamp: Time.current.utc.iso8601
    }
  end

  def summary
    done_col_ids = Column.where("LOWER(name) = ?", "done").pluck(:id)
    done_count = done_col_ids.empty? ? 0 : Issue.where(column_id: done_col_ids).count
    total = Issue.count
    render json: {
      issues_total: total,
      open_issues: total - done_count,
      done_issues: done_count,
      teams_total: Team.count
    }
  end

  def priorities
    counts = Issue.unscoped.group(:priority).count
    render json: {
      low: counts["low"] || 0,
      medium: counts["medium"] || 0,
      high: counts["high"] || 0,
      critical: counts["critical"] || 0
    }
  end

  def activity_stats
    render json: {
      activities_total: Activity.count,
      comments_total: Comment.count,
      webhooks_total: Webhook.count
    }
  end

  def storage_stats
    render json: {
      blobs_count: ActiveStorage::Blob.count,
      attachments_count: ActiveStorage::Attachment.count,
      total_bytes: ActiveStorage::Blob.sum(:byte_size)
    }
  end

  def team_counts
    render json: {
      teams_total: Team.count,
      memberships_total: TeamMember.count,
      invitations_total: TeamInvitation.count
    }
  end

  def webhook_stats
    active = Webhook.where(active: true).count
    total = Webhook.count
    render json: {
      webhooks_total: total,
      active_webhooks: active,
      inactive_webhooks: total - active
    }
  end

  def worklog_stats
    total = Worklog.count
    total_minutes = Worklog.sum(:minutes)
    avg_minutes = total.positive? ? (total_minutes.to_f / total).round(2) : 0.0
    render json: {
      worklogs_total: total,
      total_minutes: total_minutes,
      avg_minutes: avg_minutes
    }
  end

  def comment_stats
    render json: {
      comments_total: Comment.count,
      issues_with_comments: Comment.distinct.count(:issue_id)
    }
  end

  def attachment_stats
    render json: {
      blobs_total: ActiveStorage::Blob.count,
      attachments_total: ActiveStorage::Attachment.count,
      total_bytes: ActiveStorage::Blob.sum(:byte_size)
    }
  end

  def subtask_stats
    total = Subtask.count
    completed = Subtask.where(completed: true).count
    render json: {
      subtasks_total: total,
      completed_subtasks: completed,
      pending_subtasks: total - completed
    }
  end

  def sprint_stats
    render json: {
      sprints_total: Sprint.count,
      active_sprints: Sprint.where(status: "active").count
    }
  end

  def label_stats
    render json: {
      labels_total: Label.count,
      assigned_labels_total: IssueLabel.count
    }
  end

  def watcher_stats
    render json: {
      watchers_total: IssueWatcher.count,
      watched_issues_count: IssueWatcher.distinct.count(:issue_id)
    }
  end

  def activity_counts
    render json: {
      activities_total: Activity.count,
      notifications_total: Notification.count,
      unread_notifications: Notification.unread.count
    }
  end
end
