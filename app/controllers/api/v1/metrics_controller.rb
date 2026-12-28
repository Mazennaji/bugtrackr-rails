class Api::V1::MetricsController < ApplicationController
  skip_before_action :authenticate_user!, raise: false

  def show
    render json: {
      users_total: User.count,
      teams_total: Team.count,
      projects_total: Project.count,
      issues_total: Issue.count,
      webhooks_active_total: Webhook.where(active: true).count,
      worklogs_minutes_total: Worklog.sum(:minutes),
      timestamp: Time.current.iso8601
    }
  end
end
