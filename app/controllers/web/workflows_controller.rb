class Web::WorkflowsController < Web::BaseController
  def swimlanes
    return unless current_project

    @group_by = %w[assignee priority sprint].include?(params[:group_by]) ? params[:group_by] : "assignee"
    @columns = current_project.columns.order(:position).to_a
    issues = current_project.issues.includes(:column, :assignee, :sprint, :labels).by_severity.to_a

    @lanes = case @group_by
    when "priority"
      Issue::PRIORITIES.reverse.map do |prio|
        { title: "#{prio.capitalize} Priority", badge: prio, issues: issues.select { |i| i.priority == prio } }
      end
    when "sprint"
      sprint_lanes = current_project.sprints.order(created_at: :desc).map do |sp|
        { title: sp.name, badge: sp.status, issues: issues.select { |i| i.sprint_id == sp.id } }
      end
      sprint_lanes + [ { title: "Unscheduled Backlog", badge: "backlog", issues: issues.select { |i| i.sprint_id.nil? } } ]
    else
      members = current_team ? current_team.users.order(:name).to_a : []
      member_lanes = members.map do |u|
        { title: u.name, badge: "member", issues: issues.select { |i| i.assignee_id == u.id } }
      end
      member_lanes + [ { title: "Unassigned", badge: "unassigned", issues: issues.select { |i| i.assignee_id.nil? } } ]
    end
  end

  def backlog
    return unless current_project

    @columns = current_project.columns.order(:position)
    @sprints = current_project.sprints.where.not(status: "completed").order(created_at: :desc)
    @active_sprint = @sprints.find { |s| s.status == "active" }
    @team_users = current_team ? current_team.users.order(:name) : []
    @backlog_issues = current_project.issues.where(sprint_id: nil).includes(:column, :assignee, :labels).by_severity
  end

  def groom_issue
    return redirect_to web_backlog_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    attrs = {}
    attrs[:priority] = params[:priority] if Issue::PRIORITIES.include?(params[:priority])
    if params.key?(:assignee_id)
      attrs[:assignee_id] = params[:assignee_id].present? ? current_team.users.find(params[:assignee_id]).id : nil
    end
    if params.key?(:sprint_id)
      attrs[:sprint_id] = params[:sprint_id].present? ? current_project.sprints.find(params[:sprint_id]).id : nil
    end
    issue.update!(attrs)
    issue.record_activity!(user: current_user, action: "updated", metadata: { groomed: true })
    redirect_to web_backlog_path, notice: "Refined Issue ##{issue.id}."
  end

  SLA_TARGETS_HOURS = {
    "critical" => 24,
    "high" => 72,
    "medium" => 168,
    "low" => 336
  }.freeze

  def retro
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :desc).to_a
    @sprint = if params[:sprint_id].present?
      @sprints.find { |s| s.id == params[:sprint_id].to_i }
    else
      @sprints.find { |s| s.status == "active" } || @sprints.first
    end
    return unless @sprint

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    sprint_issues = @sprint.issues.includes(:column, :assignee, :labels).by_severity.to_a
    @shipped = done_col_id ? sprint_issues.select { |i| i.column_id == done_col_id } : []
    @carried_over = done_col_id ? sprint_issues.reject { |i| i.column_id == done_col_id } : sprint_issues
    @sprint_minutes = Worklog.where(issue_id: sprint_issues.map(&:id)).sum(:minutes)
    @other_sprints = @sprints.reject { |s| s.id == @sprint.id }
    @markdown = build_retro_markdown(@sprint, @shipped, @carried_over, @sprint_minutes)
  end

  def rollover_sprint
    return redirect_to web_retro_path, alert: "Select a project first." unless current_project

    from_sprint = current_project.sprints.find(params[:from_sprint_id])
    target_sprint_id = params[:to_sprint_id].presence
    target_sprint = target_sprint_id ? current_project.sprints.find(target_sprint_id) : nil

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    incomplete = from_sprint.issues
    incomplete = incomplete.where.not(column_id: done_col_id) if done_col_id
    moved_count = incomplete.count
    incomplete.update_all(sprint_id: target_sprint&.id, updated_at: Time.current)

    dest_name = target_sprint ? target_sprint.name : "Backlog"
    redirect_to web_retro_path(sprint_id: from_sprint.id), notice: "Rolled over #{moved_count} incomplete issue(s) to #{dest_name}."
  end

  def download_retro
    return redirect_to web_retro_path, alert: "Select a project first." unless current_project

    sprint = current_project.sprints.find(params[:sprint_id])
    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    sprint_issues = sprint.issues.includes(:column, :assignee).by_severity.to_a
    shipped = done_col_id ? sprint_issues.select { |i| i.column_id == done_col_id } : []
    carried = done_col_id ? sprint_issues.reject { |i| i.column_id == done_col_id } : sprint_issues
    mins = Worklog.where(issue_id: sprint_issues.map(&:id)).sum(:minutes)

    send_data build_retro_markdown(sprint, shipped, carried, mins),
              filename: "#{sprint.name.parameterize}-retrospective.md",
              type: "text/markdown; charset=utf-8"
  end

  def sla
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    open_scope = current_project.issues.includes(:column, :assignee).by_severity
    open_scope = open_scope.where.not(column_id: done_col_id) if done_col_id

    now = Time.current
    @sla_rows = open_scope.map do |issue|
      prio = issue.priority.presence || "medium"
      target_h = SLA_TARGETS_HOURS.fetch(prio, 168)
      elapsed_h = ((now - issue.created_at) / 3600.0).round(1)
      pct = ((elapsed_h / target_h) * 100).round
      state = if elapsed_h > target_h
        "breached"
      elsif pct >= 75
        "at_risk"
      else
        "on_track"
      end
      { issue: issue, target_h: target_h, elapsed_h: elapsed_h, pct: pct, state: state }
    end

    @breached_count = @sla_rows.count { |r| r[:state] == "breached" }
    @at_risk_count = @sla_rows.count { |r| r[:state] == "at_risk" }
    @on_track_count = @sla_rows.count { |r| r[:state] == "on_track" }
    @compliance_pct = @sla_rows.any? ? (((@sla_rows.size - @breached_count).to_f / @sla_rows.size) * 100).round : 100
  end

  def checklists
    return unless current_project

    @filter = %w[all open completed].include?(params[:filter]) ? params[:filter] : "open"
    base = Subtask.joins(issue: :column)
                  .where(columns: { project_id: current_project.id })
                  .includes(issue: :column)
                  .reorder(created_at: :desc)

    @total_subtasks = base.count
    @done_subtasks = base.where(completed: true).count
    @open_subtasks = @total_subtasks - @done_subtasks
    @completion_pct = @total_subtasks.positive? ? ((@done_subtasks.to_f / @total_subtasks) * 100).round : 0

    @subtasks = case @filter
    when "open" then base.where(completed: false)
    when "completed" then base.where(completed: true)
    else base
    end
  end

  def toggle_checklist_item
    return redirect_to web_checklists_path, alert: "Select a project first." unless current_project

    subtask = Subtask.joins(issue: :column).where(columns: { project_id: current_project.id }).find(params[:id])
    subtask.toggle!
    redirect_to web_checklists_path(filter: params[:filter]), notice: "Updated checklist item '#{subtask.title}'."
  end

  def heatmap
    return unless current_project

    @team_users = current_team ? current_team.users.order(:name) : []
    @selected_user_id = params[:user_id].presence&.to_i
    start_date = 11.weeks.ago.beginning_of_week(:sunday).to_date
    end_date = Date.current.end_of_week(:sunday)

    acts = Activity.joins(issue: :column).where(columns: { project_id: current_project.id }, created_at: start_date.beginning_of_day..end_date.end_of_day)
    comments = Comment.joins(issue: :column).where(columns: { project_id: current_project.id }, created_at: start_date.beginning_of_day..end_date.end_of_day)
    logs = Worklog.joins(issue: :column).where(columns: { project_id: current_project.id }, logged_at: start_date.beginning_of_day..end_date.end_of_day)

    if @selected_user_id
      acts = acts.where(user_id: @selected_user_id)
      comments = comments.where(user_id: @selected_user_id)
      logs = logs.where(user_id: @selected_user_id)
    end

    counts = Hash.new(0)
    acts.pluck(:created_at).each { |t| counts[t.to_date] += 1 }
    comments.pluck(:created_at).each { |t| counts[t.to_date] += 1 }
    logs.pluck(:logged_at).compact.each { |t| counts[t.to_date] += 1 }

    @days = (start_date..end_date).map { |d| { date: d, count: counts[d] } }
    @weeks = @days.each_slice(7).to_a
    @total_contributions = @days.sum { |d| d[:count] }
    @active_days = @days.count { |d| d[:count].positive? }
    @peak_day = @days.max_by { |d| d[:count] }
  end

  def bottlenecks
    return unless current_project

    columns = current_project.columns.order(:position).includes(issues: :assignee).to_a
    now = Time.current
    total_issues = [ columns.sum { |c| c.issues.size }, 1 ].max

    @stage_rows = columns.each_with_index.map do |col, idx|
      items = col.issues.to_a
      ages_h = items.map { |i| ((now - i.updated_at) / 3600.0).round(1) }
      avg_age_h = ages_h.any? ? (ages_h.sum / ages_h.size).round(1) : 0
      oldest = items.min_by(&:updated_at)
      is_terminal = columns.size > 1 && idx == columns.size - 1
      wip_alert = !is_terminal && idx.positive? && items.size >= 5
      share_pct = ((items.size.to_f / total_issues) * 100).round
      { column: col, count: items.size, avg_age_h: avg_age_h, oldest: oldest, is_terminal: is_terminal, wip_alert: wip_alert, share_pct: share_pct }
    end
  end

  PRIORITY_EFFORT_HOURS = { "critical" => 8.0, "high" => 5.0, "medium" => 3.0, "low" => 1.5 }.freeze

  def planner
    return unless current_project

    @sprints = current_project.sprints.where.not(status: "completed").order(created_at: :desc).to_a
    @sprint = if params[:sprint_id].present?
      @sprints.find { |s| s.id == params[:sprint_id].to_i }
    else
      @sprints.find { |s| s.status == "active" } || @sprints.first
    end
    @hours_per_member = params[:hours_per_member].to_i.positive? ? params[:hours_per_member].to_i.clamp(4, 80) : 20
    @member_count = current_team ? [ current_team.team_members.count, 1 ].max : 1
    @capacity_hours = @member_count * @hours_per_member

    @backlog_issues = current_project.issues.where(sprint_id: nil).includes(:column, :assignee).by_severity
    @sprint_issues = @sprint ? @sprint.issues.includes(:column, :assignee).by_severity.to_a : []
    @planned_hours = @sprint_issues.sum { |i| PRIORITY_EFFORT_HOURS.fetch(i.priority.to_s, 3.0) }.round(1)
    @utilization_pct = @capacity_hours.positive? ? ((@planned_hours / @capacity_hours) * 100).round : 0
  end

  def schedule_issue
    return redirect_to web_planner_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    target_sprint = params[:sprint_id].present? ? current_project.sprints.find(params[:sprint_id]) : nil
    issue.update!(sprint: target_sprint)
    redirect_to web_planner_path(sprint_id: params[:view_sprint_id], hours_per_member: params[:hours_per_member]),
                notice: target_sprint ? "Scheduled ##{issue.id} into #{target_sprint.name}." : "Moved ##{issue.id} back to Backlog."
  end

  private

  def build_retro_markdown(sprint, shipped, carried, mins)
    total = shipped.size + carried.size
    rate = total.positive? ? ((shipped.size.to_f / total) * 100).round : 0
    lines = [
      "# Sprint Retrospective: #{sprint.name}",
      "",
      "- Status: #{sprint.status}",
      "- Goal: #{sprint.goal.presence || 'Not specified'}",
      "- Completion Rate: #{rate}% (#{shipped.size} shipped / #{total} total)",
      "- Logged Effort: #{(mins / 60.0).round(1)}h",
      "",
      "## What Went Well (Shipped)"
    ]
    if shipped.empty?
      lines << "- No completed issues recorded yet."
    else
      shipped.each { |i| lines << "- **##{i.id}** #{i.title} (#{i.assignee&.name || 'Unassigned'})" }
    end
    lines << ""
    lines << "## Carried Over / Needs Follow-Up"
    if carried.empty?
      lines << "- Nothing carried over! 100% of planned scope completed."
    else
      carried.each { |i| lines << "- **##{i.id}** #{i.title} [#{i.column.name}, #{i.priority}]" }
    end
    lines.join("\n")
  end
end
