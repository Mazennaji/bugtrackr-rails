class Api::V1::ProjectAnalyticsController < ApplicationController
  before_action :set_project

  def show
    issues = @project.issues.unscope(:order)
    active_sprint = @project.sprints.active.order(created_at: :desc).first

    render json: {
      project_id: @project.id,
      total_issues: issues.count,
      overdue_issues: issues.where("due_date < ?", Time.current).count,
      unassigned_issues: issues.where(assignee_id: nil).count,
      total_logged_minutes: Worklog.joins(:issue).where(issues: { id: issues.select(:id) }).sum(:minutes),
      by_column: @project.columns.includes(:issues).each_with_object({}) { |col, hash| hash[col.name] = col.issues.size },
      by_priority: Issue::PRIORITIES.each_with_object({}) { |prio, hash| hash[prio] = issues.where(priority: prio).count },
      by_assignee: assignee_breakdown(issues),
      active_sprint: active_sprint ? { id: active_sprint.id, name: active_sprint.name, progress: active_sprint.progress } : nil
    }
  end

  private

  def set_project
    team = current_user.teams.find(params[:team_id])
    @project = team.projects.find(params[:project_id])
  end

  def assignee_breakdown(issues)
    counts = issues.where.not(assignee_id: nil).group(:assignee_id).count
    users = User.where(id: counts.keys).index_by(&:id)

    counts.map do |user_id, count|
      user = users[user_id]
      { user_id: user_id, name: user&.name, count: count }
    end
  end
end
