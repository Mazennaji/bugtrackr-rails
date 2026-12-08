class Web::ViewsController < Web::BaseController
  def dashboard
    if current_project
      project_issues = current_project.issues.includes(:column, :labels)
      @total_issues = project_issues.count
      @overdue_issues = project_issues.where("due_date < ?", Time.current).order(:due_date).limit(10)
      @due_soon_issues = project_issues.where(due_date: Time.current..7.days.from_now).order(:due_date).limit(10)
      @active_sprint = current_project.sprints.find_by(status: "active")
      @recent_activities = Activity.joins(issue: :column)
                                   .where(columns: { project_id: current_project.id })
                                   .includes(:user, :issue)
                                   .recent
                                   .limit(8)
    else
      @total_issues = 0
      @overdue_issues = []
      @due_soon_issues = []
      @recent_activities = []
    end

    @watched_issues = Issue.joins(:issue_watchers)
                           .where(issue_watchers: { user_id: current_user.id })
                           .includes(:column)
                           .order(updated_at: :desc)
                           .limit(8)
    @bookmarked_issues = current_user.bookmarks.includes(issue: :column).order(created_at: :desc).limit(6).map(&:issue)
    @weekly_minutes = Worklog.where(user_id: current_user.id, logged_at: 7.days.ago..Time.current).sum(:minutes)
  end

  def activity
    return unless current_project

    @action_filter = params[:action_type].to_s.strip
    scope = Activity.joins(issue: :column)
                    .where(columns: { project_id: current_project.id })
                    .includes(:user, issue: :column)
                    .recent
    scope = scope.where(action: @action_filter) if @action_filter.present? && Activity::ACTIONS.include?(@action_filter)
    @activities = scope.limit(100)
  end

  def issues_list
    return unless current_project

    @query = params[:q].to_s.strip
    @priority_filter = params[:priority].to_s.strip
    @column_filter = params[:column_id].to_s.strip
    @sprint_filter = params[:sprint_id].to_s.strip
    @sort = params[:sort].to_s.presence || "newest"
    @columns = current_project.columns.order(:position)
    @sprints = current_project.sprints.order(created_at: :desc)

    scope = current_project.issues.includes(:column, :sprint, :labels, :subtasks)
    scope = scope.where("issues.title ILIKE :q OR issues.description ILIKE :q", q: "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%") if @query.present?
    scope = scope.where(priority: @priority_filter) if @priority_filter.present? && Issue.priorities.key?(@priority_filter)
    scope = scope.where(column_id: @column_filter) if @column_filter.present?
    scope = scope.where(sprint_id: @sprint_filter) if @sprint_filter.present?

    @issues = case @sort
    when "oldest" then scope.order(created_at: :asc)
    when "due_date" then scope.order(Arel.sql("due_date ASC NULLS LAST"))
    when "priority" then scope.order(priority: :desc, created_at: :desc)
    when "title" then scope.order(title: :asc)
    else scope.order(created_at: :desc)
    end
  end

  def bulk_issues
    return redirect_to web_issues_list_path, alert: "Select a project first." unless current_project

    ids = Array(params[:issue_ids]).map(&:to_i).uniq
    return redirect_to web_issues_list_path, alert: "Select at least one issue." if ids.empty?

    issues = current_project.issues.where(id: ids)
    count = issues.count

    case params[:bulk_action]
    when "move"
      column = current_project.columns.find(params[:target_column_id])
      issues.find_each do |issue|
        from = issue.column.name
        issue.update!(column: column)
        issue.record_activity!(user: current_user, action: "moved", metadata: { from: from, to: column.name })
      end
      redirect_to web_issues_list_path, notice: "Moved #{count} issue(s) to #{column.name}."
    when "priority"
      return redirect_to web_issues_list_path, alert: "Invalid priority." unless Issue.priorities.key?(params[:target_priority])

      issues.update_all(priority: Issue.priorities[params[:target_priority]], updated_at: Time.current)
      redirect_to web_issues_list_path, notice: "Updated priority to #{params[:target_priority]} for #{count} issue(s)."
    when "sprint"
      sprint_id = params[:target_sprint_id].presence
      if sprint_id
        sprint = current_project.sprints.find(sprint_id)
        issues.update_all(sprint_id: sprint.id, updated_at: Time.current)
        redirect_to web_issues_list_path, notice: "Assigned #{count} issue(s) to sprint '#{sprint.name}'."
      else
        issues.update_all(sprint_id: nil, updated_at: Time.current)
        redirect_to web_issues_list_path, notice: "Removed #{count} issue(s) from sprint."
      end
    when "delete"
      issues.destroy_all
      redirect_to web_issues_list_path, notice: "Deleted #{count} issue(s)."
    else
      redirect_to web_issues_list_path, alert: "Choose a valid bulk action."
    end
  end
end
