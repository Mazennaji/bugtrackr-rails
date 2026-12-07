class Api::V1::IssuesController < ApplicationController
  include TeamAuthorizable

  before_action :set_project
  before_action :set_issue, only: [ :show, :update, :destroy, :move, :clone ]
  before_action :authorize_write_issues!, only: [ :create, :update, :move, :clone, :bulk ]
  before_action :authorize_delete_issues!, only: [ :destroy ]

  def index
    issues = @project.issues.ransack(params[:q]).result
    render json: issues
  end

  def show
    render json: @issue
  end

  def create
    column = @project.columns.find(issue_params[:column_id] || params[:column_id])
    validate_assignee_membership!(issue_params[:assignee_id])

    issue = column.issues.create!(issue_params.except(:column_id))
    issue.record_activity!(user: current_user, action: "created", metadata: { column: column.name })
    NotifyAssigneeJob.perform_later(issue.id) if issue.assignee.present?
    broadcast_board(@project)
    render json: issue, status: :created
  end

  def update
    previous_assignee_id = @issue.assignee_id
    attrs = issue_params

    if attrs[:column_id].present?
      @project.columns.find(attrs[:column_id])
    end
    validate_assignee_membership!(attrs[:assignee_id])

    @issue.update!(attrs)
    changes = @issue.saved_changes.except("updated_at")
    @issue.record_activity!(user: current_user, action: "updated", metadata: { changes: changes }) if changes.any?

    if @issue.assignee_id != previous_assignee_id && @issue.assignee.present?
      @issue.record_activity!(user: current_user, action: "assigned", metadata: { assignee_id: @issue.assignee_id })
      NotifyAssigneeJob.perform_later(@issue.id)
    end

    broadcast_board(@project)
    render json: @issue
  end

  def move
    from_column = @issue.column.name
    new_column = @project.columns.find(params[:column_id])
    @issue.update!(column: new_column)
    @issue.record_activity!(user: current_user, action: "moved", metadata: { from: from_column, to: new_column.name })
    broadcast_board(@project)
    render json: @issue
  end

  def clone
    cloned = ActiveRecord::Base.transaction do
      copy = @issue.column.issues.create!(
        title: "#{@issue.title} (Copy)",
        description: @issue.description,
        priority: @issue.priority,
        due_date: @issue.due_date,
        sprint_id: @issue.sprint_id
      )
      @issue.labels.each { |label| copy.issue_labels.create!(label: label) }
      @issue.subtasks.each { |st| copy.subtasks.create!(title: st.title, position: st.position, completed: false) }
      copy.record_activity!(user: current_user, action: "created", metadata: { cloned_from_id: @issue.id })
      copy
    end

    broadcast_board(@project)
    render json: cloned, status: :created
  end

  def bulk
    issue_ids = Array(params[:issue_ids]).map(&:to_i).uniq
    return render json: { error: "issue_ids must be provided" }, status: :unprocessable_entity if issue_ids.empty?

    updates = params.permit(:column_id, :priority, :assignee_id, :sprint_id).to_h.compact_blank
    return render json: { error: "No update attributes provided" }, status: :unprocessable_entity if updates.empty?

    @project.columns.find(updates["column_id"]) if updates["column_id"].present?
    @project.sprints.find(updates["sprint_id"]) if updates["sprint_id"].present?
    validate_assignee_membership!(updates["assignee_id"])

    issues = @project.issues.where(id: issue_ids)
    ActiveRecord::Base.transaction do
      issues.each do |issue|
        issue.update!(updates)
        issue.record_activity!(user: current_user, action: "updated", metadata: { bulk: updates })
      end
    end

    broadcast_board(@project)
    render json: { updated_count: issues.size, issue_ids: issues.map(&:id) }
  end

  def destroy
    @issue.destroy
    broadcast_board(@project)
    render json: { message: "Issue deleted" }
  end

  private

  def set_project
    @team = current_user.teams.find(params[:team_id])
    @project = @team.projects.find(params[:project_id])
  end

  def set_issue
    @issue = @project.issues.find(params[:id])
  end

  def authorize_write_issues!
    authorize_team_role!("owner", "manager", "developer")
  end

  def authorize_delete_issues!
    authorize_team_role!("owner", "manager")
  end

  def validate_assignee_membership!(assignee_id)
    return if assignee_id.blank?
    return if @team.team_members.exists?(user_id: assignee_id)

    raise ExceptionHandler::ForbiddenError, "Assignee must be a member of the team"
  end

  def issue_params
    params.require(:issue).permit(:title, :description, :priority, :due_date, :assignee_id, :column_id, :sprint_id)
  rescue ActionController::ParameterMissing
    params.permit(:title, :description, :priority, :due_date, :assignee_id, :column_id, :sprint_id)
  end

  def broadcast_board(project)
    columns = project.columns.includes(:issues)
    ActionCable.server.broadcast(
      "board_#{project.id}",
      { board: columns.as_json(include: :issues) }
    )
  rescue StandardError => e
    Rails.logger.warn("ActionCable broadcast skipped: #{e.class} - #{e.message}")
  end
end
