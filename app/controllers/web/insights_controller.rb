class Web::InsightsController < Web::BaseController
  def standup
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    @done_col = columns.size > 1 ? columns.last : nil
    in_progress_cols = columns.size > 2 ? columns[1..-2] : columns.first(1)

    @yesterday_activities = Activity.joins(issue: :column)
                                    .where(columns: { project_id: current_project.id })
                                    .where(created_at: 24.hours.ago..Time.current)
                                    .includes(:user, :issue)
                                    .recent
                                    .limit(25)
    @in_progress_issues = current_project.issues.where(column_id: in_progress_cols.map(&:id)).includes(:column, :assignee).order(priority: :desc)
    @blocked_deps = IssueDependency.joins(issue: :column)
                                   .where(columns: { project_id: current_project.id })
                                   .includes(issue: :column, blocker: :column)
    @markdown = build_standup_markdown(@yesterday_activities, @in_progress_issues, @blocked_deps)
  end

  def download_standup
    return redirect_to web_standup_path, alert: "Select a project first." unless current_project

    columns = current_project.columns.order(:position).to_a
    in_progress_cols = columns.size > 2 ? columns[1..-2] : columns.first(1)
    yesterday = Activity.joins(issue: :column).where(columns: { project_id: current_project.id }).where(created_at: 24.hours.ago..Time.current).includes(:user, :issue).recent.limit(25)
    in_progress = current_project.issues.where(column_id: in_progress_cols.map(&:id)).includes(:column, :assignee).order(priority: :desc)
    deps = IssueDependency.joins(issue: :column).where(columns: { project_id: current_project.id }).includes(:issue, :blocker)

    send_data build_standup_markdown(yesterday, in_progress, deps),
              filename: "#{current_project.name.parameterize}-standup-#{Date.current}.md",
              type: "text/markdown; charset=utf-8"
  end

  def blockers
    return unless current_project

    @done_col = current_project.columns.order(:position).last
    @dependencies = IssueDependency.joins(issue: :column)
                                   .where(columns: { project_id: current_project.id })
                                   .includes(issue: [ :column, :assignee ], blocker: [ :column, :assignee ])
                                   .order(created_at: :desc)
  end

  def resolve_blocker
    return redirect_to web_blockers_path, alert: "Select a project first." unless current_project

    done_col = current_project.columns.order(:position).last
    dep = IssueDependency.joins(issue: :column).where(columns: { project_id: current_project.id }).find(params[:id])
    blocker = dep.blocker
    blocker.update!(column: done_col) if done_col && blocker.column_id != done_col.id
    dep.destroy
    redirect_to web_blockers_path, notice: "Marked blocker ##{blocker.id} as #{done_col&.name || 'Done'} and cleared dependency."
  end

  private

  def build_standup_markdown(yesterday, in_progress, deps)
    lines = [ "# Daily Standup: #{current_project.name} (#{Date.current})", "" ]
    lines << "## Recent Updates (Last 24h)"
    if yesterday.empty?
      lines << "- No recorded updates in the last 24 hours."
    else
      yesterday.first(10).each { |a| lines << "- #{a.user.name} #{a.action} **##{a.issue_id}** #{a.issue.title}" }
    end
    lines << ""
    lines << "## In Progress Today"
    if in_progress.empty?
      lines << "- Nothing currently in progress."
    else
      in_progress.each { |i| lines << "- **##{i.id}** #{i.title} (#{i.priority}, #{i.assignee&.name || 'Unassigned'})" }
    end
    lines << ""
    lines << "## Blockers"
    if deps.empty?
      lines << "- No active blockers."
    else
      deps.each { |d| lines << "- **##{d.issue_id}** #{d.issue.title} is blocked by **##{d.blocker_id}** #{d.blocker.title}" }
    end
    lines.join("\n")
  end
end
