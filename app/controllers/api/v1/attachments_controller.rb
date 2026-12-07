class Api::V1::AttachmentsController < ApplicationController
  include TeamAuthorizable

  before_action :set_issue
  before_action :authorize_manage_attachments!, only: [ :create, :destroy ]

  def index
    render json: @issue.attachments.map { |attachment| attachment_json(attachment) }
  end

  def create
    files = Array(params[:files].presence || params[:file]).compact
    if files.empty?
      return render json: { error: "No file provided" }, status: :unprocessable_entity
    end

    @issue.attachments.attach(files)
    unless @issue.valid?
      @issue.attachments.last(files.size).each(&:purge)
      return render json: { error: @issue.errors.full_messages.to_sentence }, status: :unprocessable_entity
    end

    created = @issue.attachments.last(files.size)
    render json: created.map { |attachment| attachment_json(attachment) }, status: :created
  end

  def destroy
    attachment = @issue.attachments.find(params[:id])
    attachment.purge
    render json: { message: "Attachment deleted" }
  end

  private

  def set_issue
    @team = current_user.teams.find(params[:team_id])
    project = @team.projects.find(params[:project_id])
    @issue = project.issues.find(params[:issue_id])
  end

  def authorize_manage_attachments!
    authorize_team_role!("owner", "manager", "developer")
  end

  def attachment_json(attachment)
    {
      id: attachment.id,
      filename: attachment.filename.to_s,
      content_type: attachment.content_type,
      byte_size: attachment.byte_size,
      url: Rails.application.routes.url_helpers.rails_blob_url(attachment, only_path: true),
      created_at: attachment.created_at
    }
  end
end
