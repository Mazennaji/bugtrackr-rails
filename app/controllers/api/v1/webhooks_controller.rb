class Api::V1::WebhooksController < ApplicationController
  include TeamAuthorizable

  before_action :set_project
  before_action :authorize_manage_webhooks!
  before_action :set_webhook, only: [ :update, :destroy ]

  def index
    render json: @project.webhooks.order(created_at: :desc).map { |w| webhook_json(w) }
  end

  def create
    webhook = @project.webhooks.create!(webhook_params)
    render json: webhook_json(webhook, include_secret: true), status: :created
  end

  def update
    @webhook.update!(webhook_params)
    render json: webhook_json(@webhook)
  end

  def destroy
    @webhook.destroy
    render json: { message: "Webhook deleted" }
  end

  private

  def set_project
    @team = current_user.teams.find(params[:team_id])
    @project = @team.projects.find(params[:project_id])
  end

  def set_webhook
    @webhook = @project.webhooks.find(params[:id])
  end

  def authorize_manage_webhooks!
    authorize_team_role!("owner", "manager")
  end

  def webhook_params
    params.permit(:url, :active, events: [])
  end

  def webhook_json(webhook, include_secret: false)
    data = {
      id: webhook.id,
      project_id: webhook.project_id,
      url: webhook.url,
      events: webhook.events,
      active: webhook.active,
      created_at: webhook.created_at
    }
    data[:secret] = webhook.secret if include_secret
    data
  end
end
