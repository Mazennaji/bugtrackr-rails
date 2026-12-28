class Web::ViewsController < Web::BaseController
  def dashboard
    if current_project
      project_issues = current_project.issues.includes(:column, :labels)
      @total_issues = project_issues.count
      @columns = current_project.columns.order(:position)
      done_col = @columns.size > 1 ? @columns.last : nil
      @done_count = done_col ? project_issues.where(column_id: done_col.id).count : 0
      @completion_pct = @total_issues.positive? ? ((@done_count.to_f / @total_issues) * 100).round(1) : 0.0
      @priority_counts = Issue::PRIORITIES.index_with { |p| project_issues.where(priority: p).count }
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
      @columns = []
      @done_count = 0
      @completion_pct = 0.0
      @priority_counts = {}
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

  def dashboard_quick_issue
    return redirect_to web_dashboard_path, alert: "Select a project first." unless current_project

    col = current_project.columns.find_by(id: params[:column_id]) || current_project.columns.order(:position).first
    return redirect_to web_dashboard_path, alert: "Create a column first." unless col

    prio = Issue::PRIORITIES.include?(params[:priority]) ? params[:priority] : "medium"
    issue = col.issues.create!(title: params[:title], priority: prio, assignee: current_user)
    issue.record_activity!(user: current_user, action: "created", metadata: { column: col.name, source: "dashboard" })
    redirect_to web_dashboard_path, notice: "Created ##{issue.id} '#{issue.title}'."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_dashboard_path, alert: e.message
  end

  def activity
    return unless current_project

    @action_filter = params[:action_type].to_s.strip
    @query = params[:q].to_s.strip
    scope = Activity.joins(issue: :column)
                    .where(columns: { project_id: current_project.id })
                    .includes(:user, issue: :column)
                    .recent
    scope = scope.where(action: @action_filter) if @action_filter.present? && Activity::ACTIONS.include?(@action_filter)
    if @query.present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%"
      scope = scope.where("issues.title ILIKE :q", q: pattern)
    end
    @activities = scope.limit(100)
  end

  def export_activity_csv
    return redirect_to web_activity_path, alert: "Select a project first." unless current_project

    scope = Activity.joins(issue: :column).where(columns: { project_id: current_project.id }).includes(:user, :issue).recent.limit(200)
    escape = ->(val) { "\"#{val.to_s.gsub('"', '""')}\"" }
    rows = [ [ "Timestamp", "User", "Action", "Issue ID", "Issue Title" ].map(&escape).join(",") ]
    scope.each { |a| rows << [ a.created_at.iso8601, a.user.name, a.action, a.issue_id, a.issue.title ].map(&escape).join(",") }
    send_data "#{rows.join("\n")}\n", filename: "#{current_project.name.parameterize.presence || 'project'}-activity.csv", type: "text/csv; charset=utf-8"
  end

  def issues_list
    return unless current_project

    @query = params[:q].to_s.strip
    @priority_filter = params[:priority].to_s.strip
    @column_filter = params[:column_id].to_s.strip
    @sprint_filter = params[:sprint_id].to_s.strip
    @unassigned_only = params[:unassigned] == "1"
    @sort = params[:sort].to_s.presence || "newest"
    @columns = current_project.columns.order(:position)
    @sprints = current_project.sprints.order(created_at: :desc)
    @labels = current_project.labels.order(:name)
    @team_users = current_team ? current_team.users.order(:name) : []

    scope = current_project.issues.includes(:column, :sprint, :assignee, :labels, :subtasks)
    scope = scope.where("issues.title ILIKE :q OR issues.description ILIKE :q", q: "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%") if @query.present?
    scope = scope.where(priority: @priority_filter) if @priority_filter.present? && Issue::PRIORITIES.include?(@priority_filter)
    scope = scope.where(column_id: @column_filter) if @column_filter.present?
    scope = scope.where(sprint_id: @sprint_filter) if @sprint_filter.present?
    scope = scope.where(assignee_id: nil) if @unassigned_only

    @issues = case @sort
    when "oldest" then scope.reorder(created_at: :asc)
    when "due_date" then scope.reorder(Arel.sql("issues.due_date ASC NULLS LAST, issues.created_at DESC"))
    when "priority" then scope.by_severity
    when "title" then scope.reorder(title: :asc)
    else scope.reorder(created_at: :desc)
    end
  end

  def export_issues_list_csv
    return redirect_to web_issues_list_path, alert: "Select a project first." unless current_project

    scope = current_project.issues.includes(:column, :sprint, :assignee)
    if params[:q].present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)}%"
      scope = scope.where("issues.title ILIKE :q OR issues.description ILIKE :q", q: pattern)
    end
    scope = scope.where(priority: params[:priority]) if params[:priority].present? && Issue::PRIORITIES.include?(params[:priority])
    scope = scope.where(column_id: params[:column_id]) if params[:column_id].present?
    scope = scope.where(sprint_id: params[:sprint_id]) if params[:sprint_id].present?
    scope = scope.where(assignee_id: nil) if params[:unassigned] == "1"

    escape = ->(val) { "\"#{val.to_s.gsub('"', '""')}\"" }
    rows = [ [ "ID", "Title", "Priority", "Stage", "Sprint", "Assignee", "Due Date" ].map(&escape).join(",") ]
    scope.by_severity.each do |i|
      rows << [ i.id, i.title, i.priority, i.column.name, i.sprint&.name || "Backlog", i.assignee&.name || "Unassigned", i.due_date&.to_date ].map(&escape).join(",")
    end
    send_data "#{rows.join("\n")}\n", filename: "#{current_project.name.parameterize.presence || 'project'}-issues.csv", type: "text/csv; charset=utf-8"
  end

  def create_settings_column
    return redirect_to web_settings_path, alert: "Select a project first." unless current_project

    next_pos = (current_project.columns.maximum(:position) || 0) + 1
    col = current_project.columns.create!(name: params[:name], position: next_pos)
    redirect_to web_settings_path, notice: "Added column '#{col.name}'."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_settings_path, alert: e.message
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
      return redirect_to web_issues_list_path, alert: "Invalid priority." unless Issue::PRIORITIES.include?(params[:target_priority])

      issues.update_all(priority: params[:target_priority], updated_at: Time.current)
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
    when "assign"
      assignee_id = params[:target_assignee_id].presence
      if assignee_id
        member_user = current_team.users.find(assignee_id)
        issues.update_all(assignee_id: member_user.id, updated_at: Time.current)
        redirect_to web_issues_list_path, notice: "Assigned #{count} issue(s) to #{member_user.name}."
      else
        issues.update_all(assignee_id: nil, updated_at: Time.current)
        redirect_to web_issues_list_path, notice: "Unassigned #{count} issue(s)."
      end
    when "add_label"
      return redirect_to web_issues_list_path, alert: "Choose a target label." if params[:target_label_id].blank?

      label = current_project.labels.find(params[:target_label_id])
      issues.find_each { |issue| issue.issue_labels.find_or_create_by!(label: label) }
      redirect_to web_issues_list_path, notice: "Applied label '#{label.name}' to #{count} issue(s)."
    when "remove_label"
      return redirect_to web_issues_list_path, alert: "Choose a target label." if params[:target_label_id].blank?

      label = current_project.labels.find(params[:target_label_id])
      IssueLabel.where(issue_id: issues.select(:id), label_id: label.id).delete_all
      redirect_to web_issues_list_path, notice: "Removed label '#{label.name}' from #{count} issue(s)."
    when "delete"
      issues.destroy_all
      redirect_to web_issues_list_path, notice: "Deleted #{count} issue(s)."
    else
      redirect_to web_issues_list_path, alert: "Choose a valid bulk action."
    end
  end

  def calendar
    @month_start = parse_month_param(params[:month])
    @month_end = @month_start.end_of_month
    @prev_month = (@month_start - 1.month).strftime("%Y-%m")
    @next_month = (@month_start + 1.month).strftime("%Y-%m")
    @calendar_start = @month_start.beginning_of_week(:sunday)
    @calendar_end = @month_end.end_of_week(:sunday)

    if current_project
      scheduled = current_project.issues.includes(:column).where(due_date: @calendar_start.beginning_of_day..@calendar_end.end_of_day).order(:due_date)
      @issues_by_date = scheduled.group_by { |i| i.due_date.to_date }
      @unscheduled_issues = current_project.issues.includes(:column).where(due_date: nil).order(created_at: :desc).limit(15)
    else
      @issues_by_date = {}
      @unscheduled_issues = []
    end
  end

  def export_calendar_ics
    return redirect_to web_calendar_path, alert: "Select a project first." unless current_project

    scheduled = current_project.issues.includes(:column).where.not(due_date: nil).reorder(:due_date)
    stamp = Time.current.utc.strftime("%Y%m%dT%H%M%SZ")
    lines = [
      "BEGIN:VCALENDAR",
      "VERSION:2.0",
      "PRODID:-//BugTrackr//Project Deadlines//EN",
      "CALSCALE:GREGORIAN",
      "X-WR-CALNAME:#{ics_escape(current_project.name)} Deadlines"
    ]
    scheduled.each do |issue|
      due_utc = issue.due_date.utc
      start_utc = (due_utc - 1.hour).strftime("%Y%m%dT%H%M%SZ")
      end_utc = due_utc.strftime("%Y%m%dT%H%M%SZ")
      lines.push(
        "BEGIN:VEVENT",
        "UID:bugtrackr-issue-#{issue.id}@bugtrackr.local",
        "DTSTAMP:#{stamp}",
        "DTSTART:#{start_utc}",
        "DTEND:#{end_utc}",
        "SUMMARY:#{ics_escape("##{issue.id} #{issue.title} [#{issue.priority}]")}",
        "DESCRIPTION:#{ics_escape("Column: #{issue.column.name}\\n#{issue.description}")}",
        "END:VEVENT"
      )
    end
    lines << "END:VCALENDAR"

    send_data lines.join("\r\n"),
              filename: "#{current_project.name.parameterize}-deadlines.ics",
              type: "text/calendar; charset=utf-8"
  end

  def sprint_detail
    return redirect_to web_sprints_path, alert: "Select a project first." unless current_project

    @sprint = current_project.sprints.find(params[:id])
    @progress = @sprint.progress
    @columns = current_project.columns.order(:position)
    @sprint_issues = @sprint.issues.includes(:column, :labels).by_severity
    @issues_by_column = @sprint_issues.group_by(&:column_id)
    @backlog_issues = current_project.issues.where(sprint_id: nil).includes(:column).reorder(created_at: :desc)
  end

  def update_sprint_detail
    return redirect_to web_sprints_path, alert: "Select a project first." unless current_project

    sprint = current_project.sprints.find(params[:id])
    sprint.update!(
      name: params[:name],
      goal: params[:goal],
      starts_at: params[:starts_at].presence,
      ends_at: params[:ends_at].presence
    )
    redirect_to web_sprint_detail_path(sprint), notice: "Sprint updated."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_sprint_detail_path(sprint), alert: e.message
  end

  def export_sprint_md
    return redirect_to web_sprints_path, alert: "Select a project first." unless current_project

    sprint = current_project.sprints.find(params[:id])
    lines = [ "# Sprint: #{sprint.name} (#{sprint.status})", "Goal: #{sprint.goal.presence || 'None'}", "" ]
    current_project.columns.order(:position).each do |col|
      col_issues = sprint.issues.where(column_id: col.id).by_severity
      lines << "## #{col.name} (#{col_issues.size})"
      col_issues.each { |i| lines << "- ##{i.id} #{i.title} [#{i.priority}]" }
      lines << ""
    end
    send_data lines.join("\n"), filename: "#{sprint.name.parameterize.presence || 'sprint'}.md", type: "text/markdown; charset=utf-8"
  end

  def assign_sprint_issue
    return redirect_to web_sprints_path, alert: "Select a project first." unless current_project

    sprint = current_project.sprints.find(params[:id])
    issue = current_project.issues.find(params[:issue_id])
    issue.update!(sprint: sprint)
    redirect_to web_sprint_detail_path(sprint), notice: "Added Issue ##{issue.id} to #{sprint.name}."
  end

  def remove_sprint_issue
    return redirect_to web_sprints_path, alert: "Select a project first." unless current_project

    sprint = current_project.sprints.find(params[:id])
    issue = sprint.issues.find(params[:issue_id])
    issue.update!(sprint: nil)
    redirect_to web_sprint_detail_path(sprint), notice: "Removed Issue ##{issue.id} from #{sprint.name}."
  end

  def time_reports
    return unless current_project

    @days = params[:days].to_s
    @user_filter = params[:user_id].to_s.strip
    @team_users = current_team ? current_team.users.order(:name) : []
    scope = Worklog.joins(issue: :column)
                   .where(columns: { project_id: current_project.id })
                   .includes(:user, issue: :column)
                   .recent
    scope = scope.where("worklogs.created_at >= ?", @days.to_i.days.ago) if %w[7 30].include?(@days)
    scope = scope.where(user_id: @user_filter) if @user_filter.present?
    @worklogs = scope
    @total_minutes = @worklogs.sum(:minutes)
    @by_user = @worklogs.group_by(&:user).transform_values { |logs| logs.sum(&:minutes) }.sort_by { |_, mins| -mins }
    @by_issue = @worklogs.group_by(&:issue).transform_values { |logs| logs.sum(&:minutes) }.sort_by { |_, mins| -mins }
  end

  def export_timesheet_md
    return redirect_to web_time_reports_path, alert: "Select a project first." unless current_project

    logs = Worklog.joins(issue: :column).where(columns: { project_id: current_project.id }).includes(:user, :issue).to_a
    total_mins = logs.sum(&:minutes)
    lines = [ "# Time Report: #{current_project.name}", "Total: #{(total_mins / 60.0).round(2)}h (#{total_mins}m)", "", "## By Member" ]
    logs.group_by(&:user).each do |u, list|
      mins = list.sum(&:minutes)
      lines << "- **#{u.name}**: #{(mins / 60.0).round(2)}h (#{mins}m)"
    end
    send_data lines.join("\n"), filename: "#{current_project.name.parameterize.presence || 'project'}-time-report.md", type: "text/markdown; charset=utf-8"
  end

  def export_timesheet_csv
    return redirect_to web_time_reports_path, alert: "Select a project first." unless current_project

    worklogs = Worklog.joins(issue: :column)
                      .where(columns: { project_id: current_project.id })
                      .includes(:user, :issue)
                      .recent
    rows = worklogs.map do |w|
      [ w.logged_at&.iso8601, w.user.name, "##{w.issue_id}", w.issue.title, w.minutes, (w.minutes / 60.0).round(2), w.note ]
    end
    csv_data = CsvBuilder.generate(
      headers: [ "Logged At", "User", "Issue ID", "Issue Title", "Minutes", "Hours", "Note" ],
      rows: rows
    )
    send_data csv_data,
              filename: "#{current_project.name.parameterize}-timesheet-#{Date.current}.csv",
              type: "text/csv; charset=utf-8"
  end

  def settings
    @team_member = current_team&.team_members&.find_by(user_id: current_user.id)
  end

  def update_project_settings
    return redirect_to web_settings_path, alert: "Select a project first." unless current_project

    current_project.update!(name: params[:name], description: params[:description])
    redirect_to web_settings_path, notice: "Project '#{current_project.name}' updated."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_settings_path, alert: e.message
  end

  def destroy_project
    return redirect_to web_settings_path, alert: "Select a project first." unless current_project

    name = current_project.name
    current_project.destroy
    session[:project_id] = nil
    redirect_to root_path, notice: "Project '#{name}' deleted."
  end

  def clone_project
    return redirect_to web_settings_path, alert: "Select a project first." unless current_project

    new_name = params[:name].to_s.strip.presence || "#{current_project.name} (Copy)"
    cloned = ActiveRecord::Base.transaction do
      proj = current_team.projects.create!(name: new_name, description: current_project.description)
      current_project.columns.order(:position).each do |col|
        proj.columns.create!(name: col.name, position: col.position)
      end
      current_project.labels.each do |lbl|
        proj.labels.create!(name: lbl.name, color: lbl.color)
      end
      current_project.issue_templates.each do |tpl|
        proj.issue_templates.create!(
          name: tpl.name,
          title_prefix: tpl.title_prefix,
          description_template: tpl.description_template,
          default_priority: tpl.default_priority
        )
      end
      proj
    end
    session[:project_id] = cloned.id
    redirect_to web_board_path, notice: "Cloned structure into new project '#{cloned.name}'!"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_settings_path, alert: e.message
  end

  def update_team_settings
    return redirect_to web_settings_path, alert: "Select a team first." unless current_team

    membership = current_team.team_members.find_by(user_id: current_user.id)
    unless membership&.role.in?(%w[owner admin])
      return redirect_to web_settings_path, alert: "Only team owners or admins can rename the team."
    end

    current_team.update!(name: params[:name])
    redirect_to web_settings_path, notice: "Team renamed to '#{current_team.name}'."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_settings_path, alert: e.message
  end

  def export_json
    return redirect_to web_settings_path, alert: "Select a project first." unless current_project

    payload = {
      exported_at: Time.current.iso8601,
      team: current_team.name,
      project: { id: current_project.id, name: current_project.name, description: current_project.description },
      labels: current_project.labels.map { |l| { name: l.name, color: l.color } },
      sprints: current_project.sprints.map { |s| { name: s.name, goal: s.goal, status: s.status } },
      columns: current_project.columns.order(:position).includes(issues: [ :labels, :subtasks ]).map do |col|
        {
          name: col.name,
          position: col.position,
          issues: col.issues.map do |i|
            {
              id: i.id, title: i.title, description: i.description,
              priority: i.priority, due_date: i.due_date&.iso8601,
              labels: i.labels.map(&:name),
              subtasks: i.subtasks.map { |st| { title: st.title, completed: st.completed } }
            }
          end
        }
      end
    }
    send_data JSON.pretty_generate(payload),
              filename: "#{current_project.name.parameterize}-backup-#{Date.current}.json",
              type: "application/json; charset=utf-8"
  end

  def my_tasks
    @tab = params[:tab].to_s.presence || "all"
    @sort_by = params[:sort].to_s.strip
    accessible_project_ids = Project.where(team_id: current_user.team_ids).select(:id)
    base = Issue.joins(:column)
                .where(columns: { project_id: accessible_project_ids })
                .where(assignee_id: current_user.id)
                .includes(:labels, column: :project)

    @counts = {
      all: base.count,
      overdue: base.where("due_date < ?", Time.current).count,
      urgent: base.where(priority: %w[high critical]).count,
      week: base.where(due_date: Time.current..7.days.from_now).count
    }

    scoped = case @tab
    when "overdue" then base.where("due_date < ?", Time.current)
    when "urgent" then base.where(priority: %w[high critical])
    when "week" then base.where(due_date: Time.current..7.days.from_now)
    else base
    end

    @issues = case @sort_by
    when "priority" then scoped.by_severity
    when "due_date" then scoped.reorder(Arel.sql("due_date ASC NULLS LAST"))
    else scoped.reorder(created_at: :desc)
    end
  end

  def export_my_tasks_md
    accessible_project_ids = Project.where(team_id: current_user.team_ids).select(:id)
    issues = Issue.joins(:column).where(columns: { project_id: accessible_project_ids }, assignee_id: current_user.id)
                  .includes(column: :project).by_severity
    lines = [ "# My Assigned Tasks (#{issues.size})", "" ]
    issues.each do |i|
      lines << "- [ ] **##{i.id} #{i.title}** [#{i.priority}] (#{i.column.project.name} / #{i.column.name})"
    end
    send_data lines.join("\n"), filename: "my-tasks.md", type: "text/markdown; charset=utf-8"
  end

  def complete_my_task
    accessible_project_ids = Project.where(team_id: current_user.team_ids).select(:id)
    issue = Issue.joins(:column).where(columns: { project_id: accessible_project_ids }, assignee_id: current_user.id).find(params[:id])
    done_col = issue.column.project.columns.order(:position).last
    if done_col && issue.column_id != done_col.id
      issue.update!(column: done_col)
      issue.record_activity!(user: current_user, action: "moved", metadata: { to: done_col.name })
    end
    redirect_to web_my_tasks_path(tab: params[:tab], sort: params[:sort]), notice: "Moved ##{issue.id} to #{done_col&.name || 'Done'}."
  end

  def status_report
    return unless current_project

    @generated_at = Time.current
    @columns = current_project.columns.order(:position).includes(:issues)
    issues = current_project.issues.includes(:column, :labels)
    @total_issues = issues.count
    done_col = @columns.last
    @completed_issues = done_col ? done_col.issues.size : 0
    @completion_pct = @total_issues.positive? ? ((@completed_issues.to_f / @total_issues) * 100).round : 0
    @overdue_issues = issues.where("due_date < ?", Time.current).order(:due_date)
    @critical_issues = issues.where(priority: "critical").order(created_at: :desc)
    @active_sprint = current_project.sprints.find_by(status: "active")
    @total_minutes = Worklog.joins(issue: :column).where(columns: { project_id: current_project.id }).sum(:minutes)
  end

  def export_status_report_md
    return redirect_to web_status_report_path, alert: "Select a project first." unless current_project

    cols = current_project.columns.order(:position).includes(:issues)
    total = current_project.issues.count
    done_col = cols.size > 1 ? cols.last : nil
    done_count = done_col ? done_col.issues.size : 0
    lines = [
      "# Status Report: #{current_project.name}",
      "Generated: #{Time.current.utc.strftime('%Y-%m-%d %H:%M UTC')}",
      "",
      "- **Total Issues**: #{total}",
      "- **Completed**: #{done_count}",
      "",
      "## Columns"
    ]
    cols.each { |c| lines << "- **#{c.name}**: #{c.issues.size}" }
    send_data lines.join("\n"), filename: "#{current_project.name.parameterize.presence || 'project'}-status-report.md", type: "text/markdown; charset=utf-8"
  end

  def help; end

  def changelog; end

  def triage
    return unless current_project

    @columns = current_project.columns.order(:position)
    @priority_filter = Issue::PRIORITIES.include?(params[:priority]) ? params[:priority] : ""
    @team_users = current_team ? current_team.users.order(:name) : []
    scope = current_project.issues.where(assignee_id: nil).includes(:column, :labels)
    scope = scope.where(priority: @priority_filter) if @priority_filter.present?
    @unassigned_issues = scope.by_severity
  end

  def claim_issue
    return redirect_to web_triage_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    target_user = if params[:assignee_id].present? && current_team
      current_team.users.find_by(id: params[:assignee_id]) || current_user
    else
      current_user
    end
    updates = { assignee_id: target_user.id }
    updates[:priority] = params[:priority] if params[:priority].present? && Issue::PRIORITIES.include?(params[:priority])
    issue.update!(updates)
    issue.record_activity!(user: current_user, action: "assigned", metadata: { assignee: target_user.name })
    redirect_to web_triage_path, notice: "Assigned Issue ##{issue.id} to #{target_user.name}."
  end

  def workload
    return unless current_team && current_project

    @members = current_team.team_members.includes(:user).order(:role)
    issues = current_project.issues.includes(:column)
    @unassigned_count = issues.where(assignee_id: nil).count
    @member_stats = @members.map do |tm|
      assigned = issues.select { |i| i.assignee_id == tm.user_id }
      {
        user: tm.user,
        role: tm.role,
        total: assigned.size,
        urgent: assigned.count { |i| i.priority.in?(%w[high critical]) },
        overdue: assigned.count { |i| i.due_date.present? && i.due_date < Time.current }
      }
    end.sort_by { |s| -s[:total] }
    @max_load = [ @member_stats.map { |s| s[:total] }.max.to_i, 1 ].max
  end

  def deadlines
    return unless current_project

    @bucket_filter = params[:bucket].to_s.strip
    dated = current_project.issues.where.not(due_date: nil).includes(:column, :assignee).order(:due_date)
    now = Time.current
    @overdue = dated.select { |i| i.due_date < now }
    @today = dated.select { |i| i.due_date >= now && i.due_date <= now.end_of_day }
    @this_week = dated.select { |i| i.due_date > now.end_of_day && i.due_date <= 7.days.from_now }
    @later = dated.select { |i| i.due_date > 7.days.from_now }
  end

  def snooze_issue
    return redirect_to web_deadlines_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    days = params[:days].to_i.clamp(1, 30)
    base_time = [ issue.due_date || Time.current, Time.current ].max
    issue.update!(due_date: base_time + days.days)
    redirect_to web_deadlines_path, notice: "Snoozed Issue ##{issue.id} due date by +#{days} days."
  end

  def jump
    raw_id = params[:id].to_s.delete("#").strip
    return redirect_back fallback_location: web_board_path, alert: "Enter a valid issue ID." unless raw_id.match?(/\A\d+\z/)

    accessible_project_ids = Project.where(team_id: current_user.team_ids).select(:id)
    issue = Issue.joins(:column).where(columns: { project_id: accessible_project_ids }).find_by(id: raw_id.to_i)
    if issue
      session[:team_id] = issue.column.project.team_id
      session[:project_id] = issue.column.project_id
      redirect_to web_issue_path(issue)
    else
      redirect_back fallback_location: web_board_path, alert: "Issue ##{raw_id} was not found in your teams."
    end
  end

  def matrix
    return unless current_project

    grouped = current_project.issues.includes(:column, :assignee).order(created_at: :desc).group_by(&:priority)
    @quadrants = {
      "critical" => grouped["critical"] || [],
      "high" => grouped["high"] || [],
      "medium" => grouped["medium"] || [],
      "low" => grouped["low"] || []
    }
  end

  def set_priority
    return redirect_to web_matrix_path, alert: "Select a project first." unless current_project
    return redirect_to web_matrix_path, alert: "Invalid priority." unless Issue::PRIORITIES.include?(params[:priority])

    issue = current_project.issues.find(params[:id])
    issue.update!(priority: params[:priority])
    redirect_to web_matrix_path, notice: "Updated Issue ##{issue.id} priority to #{params[:priority]}."
  end

  def mentions
    @query = params[:q].to_s.strip
    @scope_filter = params[:scope].to_s.presence || "all"
    accessible_project_ids = Project.where(team_id: current_user.team_ids).select(:id)
    email_handle = ActiveRecord::Base.sanitize_sql_like(current_user.email.split("@").first)
    name_handle = ActiveRecord::Base.sanitize_sql_like(current_user.name.split.first.to_s)
    scope = Comment.joins(issue: :column)
                   .where(columns: { project_id: accessible_project_ids })
                   .includes(:user, issue: { column: :project })
    scope = if @scope_filter == "mentions_only"
      scope.where("comments.body ILIKE :eh OR comments.body ILIKE :nh", eh: "%@#{email_handle}%", nh: "%@#{name_handle}%")
    else
      scope.where("comments.user_id = :uid OR comments.body ILIKE :eh OR comments.body ILIKE :nh",
                  uid: current_user.id, eh: "%@#{email_handle}%", nh: "%@#{name_handle}%")
    end
    scope = scope.where("comments.body ILIKE :q OR issues.title ILIKE :q", q: "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%") if @query.present?
    @comments = scope.order(created_at: :desc).limit(60)
  end

  def export_mentions_md
    accessible_project_ids = Project.where(team_id: current_user.team_ids).select(:id)
    email_handle = ActiveRecord::Base.sanitize_sql_like(current_user.email.split("@").first)
    comments = Comment.joins(issue: :column)
                      .where(columns: { project_id: accessible_project_ids })
                      .where("comments.user_id = :uid OR comments.body ILIKE :eh", uid: current_user.id, eh: "%@#{email_handle}%")
                      .includes(:user, :issue)
                      .order(created_at: :desc)
                      .limit(50)
    lines = [ "# Mentions & Discussions (#{comments.size})", "" ]
    comments.each { |c| lines << "- **#{c.user.name}** on ##{c.issue_id} (#{c.issue.title}): #{c.body}" }
    send_data lines.join("\n"), filename: "mentions-digest.md", type: "text/markdown; charset=utf-8"
  end

  def directory
    return unless current_team

    @query = params[:q].to_s.strip
    @role_filter = TeamMember::ROLES.include?(params[:role]) ? params[:role] : ""
    memberships = current_team.team_members.includes(user: { avatar_attachment: :blob }).order(:role).to_a
    if @query.present?
      qd = @query.downcase
      memberships = memberships.select { |tm| tm.user.name.downcase.include?(qd) || tm.user.email.downcase.include?(qd) }
    end
    memberships = memberships.select { |tm| tm.role == @role_filter } if @role_filter.present?
    @memberships = memberships
    team_project_ids = current_team.projects.select(:id)
    @issue_counts = Issue.unscope(:order).joins(:column).where(columns: { project_id: team_project_ids }).group(:assignee_id).count
    @worklog_minutes = Worklog.joins(issue: :column).where(columns: { project_id: team_project_ids }).group(:user_id).sum(:minutes)
  end

  def export_directory_csv
    return redirect_to web_directory_path, alert: "Create a team first." unless current_team

    team_project_ids = current_team.projects.select(:id)
    issue_counts = Issue.unscope(:order).joins(:column).where(columns: { project_id: team_project_ids }).group(:assignee_id).count
    worklog_minutes = Worklog.joins(issue: :column).where(columns: { project_id: team_project_ids }).group(:user_id).sum(:minutes)
    escape = ->(val) { "\"#{val.to_s.gsub('"', '""')}\"" }
    rows = [ [ "Name", "Email", "Role", "Assigned Issues", "Hours Logged" ].map(&escape).join(",") ]
    current_team.team_members.includes(:user).order(:role).each do |tm|
      u = tm.user
      rows << [ u.name, u.email, tm.role, issue_counts[u.id].to_i, (worklog_minutes[u.id].to_i / 60.0).round(2) ].map(&escape).join(",")
    end
    send_data "#{rows.join("\n")}\n", filename: "#{current_team.name.parameterize.presence || 'team'}-directory.csv", type: "text/csv; charset=utf-8"
  end

  def velocity
    return unless current_project

    @status_filter = Sprint::STATUSES.include?(params[:status]) ? params[:status] : ""
    sprints_scope = current_project.sprints.order(created_at: :desc)
    sprints_scope = sprints_scope.where(status: @status_filter) if @status_filter.present?
    @sprint_metrics = sprints_scope.map do |sp|
      prog = sp.progress
      total = prog[:total_issues]
      done = prog[:completed_issues]
      pct = total.positive? ? ((done.to_f / total) * 100).round : 0
      { sprint: sp, total: total, done: done, pct: pct }
    end
    completed_sprints = @sprint_metrics.select { |m| m[:sprint].status == "completed" }
    @avg_velocity = completed_sprints.any? ? (completed_sprints.sum { |m| m[:done] }.to_f / completed_sprints.size).round(1) : 0
  end

  def export_velocity_csv
    return redirect_to web_velocity_path, alert: "Select a project first." unless current_project

    escape = ->(val) { "\"#{val.to_s.gsub('"', '""')}\"" }
    rows = [ [ "Sprint", "Status", "Total Issues", "Completed Issues", "Completion %" ].map(&escape).join(",") ]
    current_project.sprints.order(created_at: :desc).each do |sp|
      prog = sp.progress
      total = prog[:total_issues]
      done = prog[:completed_issues]
      pct = total.positive? ? ((done.to_f / total) * 100).round : 0
      rows << [ sp.name, sp.status, total, done, pct ].map(&escape).join(",")
    end
    send_data "#{rows.join("\n")}\n", filename: "#{current_project.name.parameterize.presence || 'project'}-velocity.csv", type: "text/csv; charset=utf-8"
  end

  def watchlist
    @query = params[:q].to_s.strip
    @priority_filter = Issue::PRIORITIES.include?(params[:priority]) ? params[:priority] : ""
    scope = IssueWatcher.where(user_id: current_user.id)
                        .includes(issue: [ :labels, { column: :project } ])
                        .order(created_at: :desc)
    @watched = scope.select do |w|
      matches_q = @query.blank? || w.issue.title.downcase.include?(@query.downcase)
      matches_p = @priority_filter.blank? || w.issue.priority == @priority_filter
      matches_q && matches_p
    end
  end

  def export_watchlist_md
    watched = IssueWatcher.where(user_id: current_user.id).includes(issue: { column: :project }).order(created_at: :desc)
    lines = [ "# Watched Issues (#{watched.size})", "" ]
    watched.each do |w|
      i = w.issue
      lines << "- **##{i.id} #{i.title}** [#{i.priority}] (#{i.column.project.name} / #{i.column.name})"
    end
    send_data lines.join("\n"), filename: "watchlist.md", type: "text/markdown; charset=utf-8"
  end

  def unwatch_item
    watcher = IssueWatcher.where(user_id: current_user.id).find(params[:id])
    watcher.destroy
    redirect_to web_watchlist_path, notice: "Removed issue from your watchlist."
  end

  def focus
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    scope = current_project.issues.includes(:column, :labels, :subtasks)
    scope = scope.where.not(column_id: done_col_id) if done_col_id
    prio_rank = { "critical" => 0, "high" => 1, "medium" => 2, "low" => 3 }
    ordered = scope.to_a.sort_by do |i|
      [ i.assignee_id == current_user.id ? 0 : 1, prio_rank.fetch(i.priority.to_s, 9), i.due_date || Time.zone.parse("2099-12-31"), i.id ]
    end
    selected = params[:issue_id].present? ? ordered.find { |i| i.id == params[:issue_id].to_i } : nil
    @primary_issue = selected || ordered.first
    @up_next = ordered.reject { |i| i.id == @primary_issue&.id }.first(5)
    @next_column = if @primary_issue
      idx = columns.index { |c| c.id == @primary_issue.column_id }
      idx && idx < columns.size - 1 ? columns[idx + 1] : nil
    end
  end

  def log_pomodoro
    return redirect_to web_focus_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    issue.worklogs.create!(user: current_user, minutes: 25, note: "25m Focus Pomodoro session")
    redirect_to web_focus_path(issue_id: issue.id), notice: "Logged 25m Focus session on Issue ##{issue.id}!"
  end

  def focus_note
    return redirect_to web_focus_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    issue.comments.create!(user: current_user, body: params[:body])
    issue.record_activity!(user: current_user, action: "commented", metadata: { source: "focus" })
    redirect_to web_focus_path(issue_id: issue.id), notice: "Added progress note to ##{issue.id}."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_focus_path(issue_id: params[:id]), alert: e.message
  end

  def release_notes
    return unless current_project

    @done_column = current_project.columns.order(:position).last
    @shipped_issues = @done_column ? @done_column.issues.includes(:labels).order(updated_at: :desc) : []
    @markdown = build_release_notes_markdown(@shipped_issues)
  end

  def download_release_notes
    return redirect_to web_release_notes_path, alert: "Select a project first." unless current_project

    done_column = current_project.columns.order(:position).last
    shipped = done_column ? done_column.issues.includes(:labels).order(updated_at: :desc) : []
    send_data build_release_notes_markdown(shipped),
              filename: "#{current_project.name.parameterize}-release-notes-#{Date.current}.md",
              type: "text/markdown; charset=utf-8"
  end

  private

  def build_release_notes_markdown(issues)
    lines = [ "# #{current_project.name} Release Notes (#{Date.current})", "" ]
    if issues.empty?
      lines << "No completed issues in the final column yet."
    else
      Issue::PRIORITIES.reverse.each do |prio|
        group = issues.select { |i| i.priority == prio }
        next if group.empty?

        lines << "## #{prio.capitalize} Priority"
        group.each do |i|
          tags = i.labels.any? ? " [#{i.labels.map(&:name).join(', ')}]" : ""
          lines << "- **##{i.id}** #{i.title}#{tags}"
        end
        lines << ""
      end
    end
    lines.join("\n")
  end

  def parse_month_param(raw)
    return Date.current.beginning_of_month if raw.blank?

    Date.strptime("#{raw}-01", "%Y-%m-%d").beginning_of_month
  rescue ArgumentError
    Date.current.beginning_of_month
  end

  def ics_escape(text)
    text.to_s.gsub("\\", "\\\\\\").gsub(";", "\\;").gsub(",", "\\,").gsub(/\r?\n/, "\\n")
  end
end
