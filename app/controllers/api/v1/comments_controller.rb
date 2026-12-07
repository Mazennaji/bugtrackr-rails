class Api::V1::CommentsController < ApplicationController
  include TeamAuthorizable

  before_action :set_issue
  before_action :set_comment, only: [ :destroy ]
  before_action :authorize_create_comment!, only: [ :create ]

  def index
    render json: @issue.comments.includes(:user)
  end

  def create
    comment = @issue.comments.create!(
      body: params[:body],
      user: current_user
    )

    @issue.record_activity!(user: current_user, action: "commented", metadata: { comment_id: comment.id })
    notify_assignee_of_comment(comment)
    NotifyMentionsJob.perform_later(comment.id)
    render json: comment, status: :created
  end

  def destroy
    can_moderate = %w[owner manager].include?(current_team_member(@team)&.role)
    unless @comment.user == current_user || can_moderate
      raise ExceptionHandler::ForbiddenError, "Not authorized to delete this comment"
    end

    @comment.destroy
    render json: { message: "Comment deleted" }
  end

  private

  def set_issue
    @team = current_user.teams.find(params[:team_id])
    project = @team.projects.find(params[:project_id])
    @issue = project.issues.find(params[:issue_id])
  end

  def set_comment
    @comment = @issue.comments.find(params[:id])
  end

  def authorize_create_comment!
    authorize_team_role!("owner", "manager", "developer")
  end

  def notify_assignee_of_comment(comment)
    return unless @issue.assignee.present?
    return if @issue.assignee == current_user

    NotificationMailer.comment_added(comment, @issue.assignee).deliver_later
  end
end
