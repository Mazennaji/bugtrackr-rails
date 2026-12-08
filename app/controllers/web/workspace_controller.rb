class Web::WorkspaceController < Web::BaseController
  def search
    @query = params[:q].to_s.strip
    if @query.present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%"
      team_ids = current_user.team_members.select(:team_id)
      @found_projects = Project.where(team_id: team_ids).where("name ILIKE :q OR description ILIKE :q", q: pattern).limit(10)
      @found_issues = Issue.joins(column: :project).includes(column: :project)
                           .where(projects: { team_id: team_ids })
                           .where("issues.title ILIKE :q OR issues.description ILIKE :q", q: pattern).limit(20)
    else
      @found_projects = []
      @found_issues = []
    end
  end

  def bookmarks
    @bookmarks = current_user.bookmarks.includes(issue: { column: :project }).order(created_at: :desc)
  end

  def sprints
    @sprints = current_project ? current_project.sprints.order(created_at: :desc) : []
  end

  def labels
    @labels = current_project ? current_project.labels.order(:name) : []
  end

  def create_label
    return redirect_to web_labels_path, alert: "Select a project first." unless current_project

    current_project.labels.create!(name: params[:name], color: params[:color].presence || "#3b82f6")
    redirect_to web_labels_path, notice: "Label created."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_labels_path, alert: e.message
  end

  def destroy_label
    label = current_project.labels.find(params[:id])
    label.destroy
    redirect_to web_labels_path, notice: "Label deleted."
  end

  def create_sprint
    return redirect_to web_sprints_path, alert: "Select a project first." unless current_project

    current_project.sprints.create!(name: params[:name], goal: params[:goal])
    redirect_to web_sprints_path, notice: "Sprint created."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_sprints_path, alert: e.message
  end

  def start_sprint
    sprint = current_project.sprints.find(params[:id])
    sprint.start!
    redirect_to web_sprints_path, notice: "Sprint started."
  end

  def complete_sprint
    sprint = current_project.sprints.find(params[:id])
    sprint.complete!
    redirect_to web_sprints_path, notice: "Sprint completed."
  end

  def analytics
    return unless current_project

    issues = current_project.issues.unscope(:order)
    @total_issues = issues.count
    @overdue_issues = issues.where("due_date < ?", Time.current).count
    @unassigned_issues = issues.where(assignee_id: nil).count
    @total_minutes = Worklog.joins(:issue).where(issues: { id: issues.select(:id) }).sum(:minutes)
    @by_column = current_project.columns.includes(:issues).map { |c| [ c.name, c.issues.size ] }
    @by_priority = Issue::PRIORITIES.map { |p| [ p, issues.where(priority: p).count ] }
  end

  def profile
  end

  def update_profile
    current_user.update!(name: params[:name], email: params[:email])
    redirect_to web_profile_path, notice: "Profile updated."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_profile_path, alert: e.message
  end

  def update_password
    unless current_user.authenticate(params[:current_password])
      return redirect_to web_profile_path, alert: "Current password is incorrect."
    end

    current_user.update!(password: params[:password], password_confirmation: params[:password_confirmation])
    redirect_to web_profile_path, notice: "Password updated."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_profile_path, alert: e.message
  end
end
