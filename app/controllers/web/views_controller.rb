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
end
