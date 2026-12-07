class Api::V1::CommentReactionsController < ApplicationController
  before_action :set_comment

  def index
    grouped = @comment.reactions.group(:emoji).count
    render json: { comment_id: @comment.id, counts: grouped, reactions: @comment.reactions }
  end

  def create
    reaction = @comment.reactions.find_or_create_by!(user: current_user, emoji: params[:emoji])
    render json: reaction, status: :created
  end

  def destroy
    reaction = @comment.reactions.find_by!(user: current_user, emoji: params[:id])
    reaction.destroy
    render json: { message: "Reaction removed" }
  end

  private

  def set_comment
    team = current_user.teams.find(params[:team_id])
    project = team.projects.find(params[:project_id])
    issue = project.issues.find(params[:issue_id])
    @comment = issue.comments.find(params[:comment_id])
  end
end
