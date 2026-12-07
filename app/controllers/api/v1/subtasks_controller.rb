class Api::V1::SubtasksController < ApplicationController
  include TeamAuthorizable

  before_action :set_issue
  before_action :set_subtask, only: [ :update, :toggle, :destroy ]
  before_action :authorize_write_subtasks!, only: [ :create, :update, :toggle, :destroy ]

  def index
    items = @issue.subtasks
    total = items.size
    completed = items.count(&:completed)

    render json: {
      total: total,
      completed: completed,
      percent: total.zero? ? 0 : ((completed.to_f / total) * 100).round,
      subtasks: items
    }
  end

  def create
    position = @issue.subtasks.count + 1
    subtask = @issue.subtasks.create!(title: params[:title], position: params[:position] || position)
    render json: subtask, status: :created
  end

  def update
    @subtask.update!(subtask_params)
    render json: @subtask
  end

  def toggle
    @subtask.toggle!
    render json: @subtask
  end

  def destroy
    @subtask.destroy
    render json: { message: "Subtask deleted" }
  end

  private

  def set_issue
    @team = current_user.teams.find(params[:team_id])
    project = @team.projects.find(params[:project_id])
    @issue = project.issues.find(params[:issue_id])
  end

  def set_subtask
    @subtask = @issue.subtasks.find(params[:id])
  end

  def authorize_write_subtasks!
    authorize_team_role!("owner", "manager", "developer")
  end

  def subtask_params
    params.permit(:title, :completed, :position)
  end
end
