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
    @weeks_count = %w[12 26 52].include?(params[:weeks].to_s) ? params[:weeks].to_i : 26
    start_date = (@weeks_count - 1).weeks.ago.beginning_of_week(:sunday).to_date
    end_date = Date.current.end_of_week(:sunday)

    acts = Activity.joins(issue: :column).where(columns: { project_id: current_project.id }, created_at: start_date.beginning_of_day..end_date.end_of_day)
    comments = Comment.joins(issue: :column).where(columns: { project_id: current_project.id }, created_at: start_date.beginning_of_day..end_date.end_of_day)
    logs = Worklog.joins(issue: :column).where(columns: { project_id: current_project.id }, logged_at: start_date.beginning_of_day..end_date.end_of_day)

    if @selected_user_id
      acts = acts.where(user_id: @selected_user_id)
      comments = comments.where(user_id: @selected_user_id)
      logs = logs.where(user_id: @selected_user_id)
    end

    act_times = acts.pluck(:created_at)
    comment_times = comments.pluck(:created_at)
    log_times = logs.pluck(:logged_at).compact

    counts = Hash.new(0)
    act_times.each { |t| counts[t.to_date] += 1 }
    comment_times.each { |t| counts[t.to_date] += 1 }
    log_times.each { |t| counts[t.to_date] += 1 }

    @days = (start_date..end_date).map { |d| { date: d, count: counts[d] } }
    @weeks = @days.each_slice(7).to_a
    @total_contributions = @days.sum { |d| d[:count] }
    @active_days = @days.count { |d| d[:count].positive? }
    @peak_day = @days.max_by { |d| d[:count] }
    @breakdown = { activities: act_times.size, comments: comment_times.size, worklogs: log_times.size }

    @longest_streak = 0
    running = 0
    @days.each do |d|
      if d[:count].positive?
        running += 1
        @longest_streak = running if running > @longest_streak
      else
        running = 0
      end
    end

    @current_streak = 0
    @days.select { |d| d[:date] <= Date.current }.reverse_each do |d|
      break if d[:count].zero?

      @current_streak += 1
    end
  end

  def export_heatmap_csv
    return redirect_to web_heatmap_path, alert: "Select a project first." unless current_project

    weeks_count = %w[12 26 52].include?(params[:weeks].to_s) ? params[:weeks].to_i : 26
    start_date = (weeks_count - 1).weeks.ago.beginning_of_week(:sunday).to_date
    end_date = Date.current.end_of_week(:sunday)
    acts = Activity.joins(issue: :column).where(columns: { project_id: current_project.id }, created_at: start_date.beginning_of_day..end_date.end_of_day)
    acts = acts.where(user_id: params[:user_id]) if params[:user_id].present?
    counts = Hash.new(0)
    acts.pluck(:created_at).each { |t| counts[t.to_date] += 1 }
    rows = [ "date,contributions" ]
    (start_date..end_date).each { |d| rows << "#{d},#{counts[d]}" }
    send_data "#{rows.join("\n")}\n", filename: "#{current_project.name.parameterize.presence || 'project'}-heatmap-#{weeks_count}w.csv", type: "text/csv; charset=utf-8"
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

  def commands
    @query = params[:q].to_s.strip.downcase
    catalog = [
      { group: "Core & Planning", title: "Kanban Board", desc: "Drag-and-drop issue board with WIP badges and quick-add", path: web_board_path },
      { group: "Core & Planning", title: "Engineering Playbooks", desc: "Launch multi-issue initiatives with checklists and dependency chains", path: web_playbooks_path },
      { group: "Core & Planning", title: "Recurring Rituals Runner", desc: "Spawn Daily, Weekly, Sprint, or Monthly issues from reusable templates", path: web_recurring_path },
      { group: "Core & Planning", title: "New Issue", desc: "Create a new issue from scratch or from a template", path: new_web_issue_path },
      { group: "Core & Planning", title: "Kanban Swimlanes", desc: "Group board columns horizontally by Assignee, Priority, or Sprint", path: web_swimlanes_path },
      { group: "Core & Planning", title: "Backlog Grooming Studio", desc: "Triage unscheduled issues with inline owner and sprint controls", path: web_backlog_path },
      { group: "Core & Planning", title: "Fibonacci Complexity & Splitter", desc: "Estimate open story points and split large subtasks into child issues", path: web_complexity_path },
      { group: "Core & Planning", title: "Issues List & Bulk Actions", desc: "Sortable table with bulk move, priority, sprint, member, and label actions", path: web_issues_list_path },
      { group: "Core & Planning", title: "Spreadsheet Grid Editor", desc: "Inline multi-row batch editor for titles, stages, priorities, owners, and due dates", path: web_grid_edit_path },
      { group: "Core & Planning", title: "Due-Date Calendar", desc: "Monthly schedule grid with .ics calendar feed export", path: web_calendar_path },
      { group: "Core & Planning", title: "Gantt Schedule & Collisions", desc: "Horizontal timeline bars and same-day assignee deadline collision detector", path: web_gantt_path },
      { group: "Core & Planning", title: "Sprints", desc: "Create, start, and complete project sprints", path: web_sprints_path },
      { group: "Core & Planning", title: "Sprint Capacity Planner", desc: "Balance team hour budgets against planned sprint scope", path: web_planner_path },
      { group: "Core & Planning", title: "Sprint Auto-Composer", desc: "Select highest value-density unblocked backlog scope for an hour budget", path: web_sprint_composer_path },
      { group: "Core & Planning", title: "Structured Query Console", desc: "Filter issues with predicates like is:open priority:critical,high -label:docs", path: web_query_console_path },
      { group: "Core & Planning", title: "Saved Views Hub", desc: "Build, share, and launch multi-criteria Kanban filter presets", path: web_saved_views_path },
      { group: "Core & Planning", title: "Completed Archive", desc: "Browse, filter, reopen, or export completed project issues", path: web_completed_path },
      { group: "Analytics & Quality", title: "Delivery Pulse Scorecard", desc: "Delivery frequency, lead time, defect rework share, and critical MTTR", path: web_delivery_pulse_path },
      { group: "Analytics & Quality", title: "OKR & Strategic Objectives", desc: "Track key-result progress and confidence across sprints and label streams", path: web_okrs_path },
      { group: "Analytics & Quality", title: "Delivery Forecast Simulator", desc: "Statistical ship-date scenarios and What-If scope simulation", path: web_forecast_path },
      { group: "Analytics & Quality", title: "Sprint Burndown Studio", desc: "Ideal vs. actual daily sprint burndown curve and required burn rate", path: web_burndown_path },
      { group: "Analytics & Quality", title: "Sprint Scope-Creep Inspector", desc: "5-signal sprint readiness, mid-sprint scope additions, and carryover pressure", path: web_sprint_health_path },
      { group: "Analytics & Quality", title: "Projects Portfolio", desc: "Compare all team projects side-by-side", path: web_portfolio_path },
      { group: "Analytics & Quality", title: "Project Benchmarks", desc: "5-dimension 0 to 100 comparative scorecard across every team project", path: web_benchmarks_path },
      { group: "Analytics & Quality", title: "Board Hygiene Scanner", desc: "Audit 5 workflow invariants with one-click policy auto-remediation", path: web_hygiene_path },
      { group: "Analytics & Quality", title: "Cumulative Flow Diagram", desc: "Stacked 14-day stage accumulation chart and daily scope ledger", path: web_cfd_path },
      { group: "Analytics & Quality", title: "Project Risk Register", desc: "Score open issues across severity, schedule, ownership, and blocker risk", path: web_risks_path },
      { group: "Analytics & Quality", title: "Project Health Score", desc: "0 to 100 risk grade based on overdue, critical, and blocked items", path: web_health_path },
      { group: "Analytics & Quality", title: "SLA Monitor", desc: "Track open issue elapsed time against priority SLA budgets", path: web_sla_path },
      { group: "Analytics & Quality", title: "Cycle-Time Percentiles", desc: "P50/P85/P95 delivery percentiles and lead-time distribution histogram", path: web_cycle_time_path },
      { group: "Analytics & Quality", title: "Incident War Room", desc: "Declare P0 incidents with 4-step response playbooks and track MTTR", path: web_incidents_path },
      { group: "Analytics & Quality", title: "Flow & Throughput", desc: "8-week created vs. completed chart and average cycle time", path: web_throughput_path },
      { group: "Analytics & Quality", title: "Column Bottlenecks", desc: "Inspect WIP saturation and oldest waiting items per column", path: web_bottlenecks_path },
      { group: "Analytics & Quality", title: "Activity Heatmap", desc: "12-week daily contribution intensity grid", path: web_heatmap_path },
      { group: "Analytics & Quality", title: "Sprint Velocity", desc: "Compare sprint completion bars and average velocity", path: web_velocity_path },
      { group: "Analytics & Quality", title: "Sprint-to-Sprint Diff", desc: "Compare any two sprints on shipped points, logged hours, and priority mix", path: web_sprint_diff_path },
      { group: "Analytics & Quality", title: "Sprint Retrospective", desc: "Review shipped vs. carried-over items and roll over incomplete work", path: web_retro_path },
      { group: "Analytics & Quality", title: "Critical Path Explorer", desc: "Rank blocking issues by transitive downstream blast radius", path: web_critical_path_path },
      { group: "Analytics & Quality", title: "Visual Dependency Graph", desc: "Topological blocker DAG map with inline dependency linking", path: web_dependency_graph_path },
      { group: "Analytics & Quality", title: "Compare & Merge Issues", desc: "Inspect two issues side-by-side and consolidate duplicate records", path: web_compare_path },
      { group: "Analytics & Quality", title: "Duplicate Finder", desc: "Detect overlapping open issue titles and close duplicates", path: web_duplicates_path },
      { group: "Analytics & Quality", title: "Stale Issues Detector", desc: "Find untouched open issues and bump or close them", path: web_stale_path },
      { group: "Analytics & Quality", title: "Label Analytics", desc: "Completion bars and overdue counts per color label", path: web_label_insights_path },
      { group: "Analytics & Quality", title: "Team Workload", desc: "Capacity bars and urgent load across every team member", path: web_workload_path },
      { group: "Analytics & Quality", title: "Workload Rebalancer", desc: "Compute and execute min-variance issue transfers across busy teammates", path: web_rebalance_path },
      { group: "Analytics & Quality", title: "Contributor Leaderboard", desc: "Rank contributors by completed work, comments, and logged hours", path: web_leaderboard_path },
      { group: "Analytics & Quality", title: "Collaboration & Bus-Factor Radar", desc: "Circular team interaction network and single-owner knowledge silo alerts", path: web_collaboration_path },
      { group: "Analytics & Quality", title: "Effort Budget & Variance", desc: "Compare estimated hour budgets against actual logged worklogs with CSV export", path: web_budget_path },
      { group: "Personal & Daily", title: "My Dashboard", desc: "Personal overview of deadlines, watched issues, and recent activity", path: web_dashboard_path },
      { group: "Personal & Daily", title: "My Tasks", desc: "All issues assigned to you across every team and project", path: web_my_tasks_path },
      { group: "Personal & Daily", title: "Focus Mode", desc: "Single-task spotlight with one-click 25m Pomodoro logging", path: web_focus_path },
      { group: "Personal & Daily", title: "Daily Focus Planner", desc: "Time-blocked Morning and Afternoon execution agenda across all teams", path: web_daily_planner_path },
      { group: "Personal & Daily", title: "My Personal Timesheet", desc: "7-day daily hours breakdown and cross-project time logger", path: web_my_timesheet_path },
      { group: "Personal & Daily", title: "Personal 1:1 & Impact Review", desc: "Compile 7d/30d/90d shipped deliverables and logged hours into Markdown", path: web_my_review_path },
      { group: "Personal & Daily", title: "Daily Standup Generator", desc: "Copy-ready 24h updates, today's tasks, and active blockers", path: web_standup_path },
      { group: "Personal & Daily", title: "Shift & Timezone Handoff", desc: "8h/16h/24h transition briefing with urgent arrivals, blockers, and questions", path: web_handoff_path },
      { group: "Personal & Daily", title: "Unanswered Questions Radar", desc: "Surface open discussion questions awaiting replies and answer inline", path: web_questions_path },
      { group: "Personal & Daily", title: "Checklists Hub", desc: "Filter and check off subtasks across the entire project", path: web_checklists_path },
      { group: "Personal & Daily", title: "Triage Queue", desc: "Claim unassigned issues in one click", path: web_triage_path },
      { group: "Personal & Daily", title: "Smart Auto-Triage", desc: "Classify priority, labels, and recommended owner automatically", path: web_auto_triage_path },
      { group: "Personal & Daily", title: "Deadline Radar", desc: "Overdue, today, and weekly deadlines with +3d and +7d snooze", path: web_deadlines_path },
      { group: "Personal & Daily", title: "Priority Matrix", desc: "2x2 urgency quadrants with one-click promote and demote", path: web_matrix_path },
      { group: "Personal & Daily", title: "Blockers Board", desc: "View and resolve blocking dependencies", path: web_blockers_path },
      { group: "Exports, Files & Config", title: "Files Gallery", desc: "Browse and download all project attachments in one place", path: web_files_path },
      { group: "Exports, Files & Config", title: "Release Notes Generator", desc: "Compile completed issues into downloadable Markdown release notes", path: web_release_notes_path },
      { group: "Exports, Files & Config", title: "Release Readiness Gate", desc: "6-point Go/No-Go launch audit with downloadable sign-off report", path: web_release_gate_path },
      { group: "Exports, Files & Config", title: "Weekly Digest", desc: "7-day executive summary with Markdown download", path: web_digest_path },
      { group: "Exports, Files & Config", title: "Stakeholder & Client Brief", desc: "RAG status update tailored for executives, clients, or engineering syncs", path: web_stakeholder_brief_path },
      { group: "Exports, Files & Config", title: "Engineering Decision Log", desc: "Record and export tagged technical and product ADR decisions", path: web_decisions_path },
      { group: "Exports, Files & Config", title: "Project Engineering Dossier", desc: "Compile architecture, sprints, roster, and risks into a Markdown handbook", path: web_dossier_path },
      { group: "Exports, Files & Config", title: "Printable Status Report", desc: "PDF-ready executive summary", path: web_status_report_path },
      { group: "Exports, Files & Config", title: "Bulk & JSON Import", desc: "Paste multi-line issues or restore a full JSON project backup", path: web_import_path },
      { group: "Exports, Files & Config", title: "Markdown Checklist Importer", desc: "Convert nested Markdown task lists into issues with subtasks and labels", path: web_markdown_import_path },
      { group: "Exports, Files & Config", title: "API Token & cURL Builder", desc: "Generate JWT bearer tokens and workspace-scoped cURL API commands", path: web_api_console_path },
      { group: "Exports, Files & Config", title: "Atom Activity Syndication", desc: "Subscribe to RFC-4287 XML project feeds for issues, comments, and events", path: web_feeds_path },
      { group: "Exports, Files & Config", title: "Workspace Audit Log", desc: "Filterable team compliance and activity ledger with CSV export", path: web_audit_log_path },
      { group: "Exports, Files & Config", title: "Email & Notification Studio", desc: "Live-preview HTML and plain-text email templates and test SMTP delivery", path: web_emails_path },
      { group: "Exports, Files & Config", title: "Labels, Templates & Webhooks", desc: "Configure color labels, issue templates, and signed webhooks", path: web_settings_path },
      { group: "Exports, Files & Config", title: "Workspace Cleanup Assistant", desc: "Safely declutter unused labels, empty closed sprints, and expired invites", path: web_cleanup_path },
      { group: "Exports, Files & Config", title: "Team Onboarding Checklist", desc: "8-point workspace setup readiness tracker with quick-jump actions", path: web_onboarding_path },
      { group: "Exports, Files & Config", title: "SLA & Escalation Monitor", desc: "Track priority SLA targets, spot breached issues, and escalate in one click", path: web_sla_monitor_path },
      { group: "Exports, Files & Config", title: "Capacity & Velocity Planner", desc: "Inspect per-member WIP load, overload warnings, and historical sprint velocity", path: web_capacity_path },
      { group: "Exports, Files & Config", title: "Changelog Builder", desc: "Generate categorized Markdown changelogs by sprint or date window", path: web_changelog_builder_path },
      { group: "Exports, Files & Config", title: "Retrospective Action Tracker", desc: "Extract TODO/ACTION items from comments and promote them into tracked issues", path: web_retro_actions_path },
      { group: "Exports, Files & Config", title: "Blocker Impact Audit", desc: "Rank super-blocker issues by downstream impact and detect dependency cycles", path: web_blocker_audit_path },
      { group: "Exports, Files & Config", title: "Scope Creep Tracker", desc: "Measure mid-sprint additions and unplanned work against initial sprint baseline", path: web_scope_creep_path },
      { group: "Exports, Files & Config", title: "Label Taxonomy Audit", desc: "Find unused labels, near-duplicate names, and unlabeled high-priority issues", path: web_label_audit_path },
      { group: "Exports, Files & Config", title: "Escalation Radar", desc: "Scan recent comments for urgency signals and bump priority in one click", path: web_escalation_radar_path },
      { group: "Exports, Files & Config", title: "Backlog Grooming Inspector", desc: "Audit unscheduled backlog issues for missing specs, priority, assignee, or labels", path: web_grooming_path },
      { group: "Exports, Files & Config", title: "Sprint Rollover Planner", desc: "Carry over incomplete sprint issues to the next planned sprint or backlog", path: web_sprint_rollover_path },
      { group: "Exports, Files & Config", title: "Dormant Issue Detector", desc: "Surface stale open issues and nudge owners or archive them in one click", path: web_dormant_issues_path },
      { group: "Exports, Files & Config", title: "Deployment Window Guard", desc: "Check Green/Yellow/Red deploy safety across critical bugs, incidents, and overdue work", path: web_deploy_guard_path },
      { group: "Exports, Files & Config", title: "Contributor Shoutouts", desc: "Rank top contributors by shipped issues, comments, and reactions", path: web_kudos_path },
      { group: "Exports, Files & Config", title: "Template Adoption Audit", desc: "Measure issue template coverage and identify unused templates", path: web_template_audit_path },
      { group: "Exports, Files & Config", title: "Project Health Scorecard", desc: "Weighted A-F engineering health grade across SLA, grooming, flow, and deploy readiness", path: web_scorecard_path },
      { group: "Exports, Files & Config", title: "Duplicate Issue Finder", desc: "Scan open issues for similar titles using token similarity scoring", path: web_duplicate_finder_path },
      { group: "Exports, Files & Config", title: "After-Hours Burn Monitor", desc: "Track off-hours and weekend comment activity to spot burnout risk", path: web_after_hours_path },
      { group: "Exports, Files & Config", title: "Unassigned Urgent Queue", desc: "Surface unassigned critical and high-priority issues for one-click claiming", path: web_unassigned_urgent_path },
      { group: "Exports, Files & Config", title: "Discussion Hotspots", desc: "Rank open issues with high comment volume and multi-person debates", path: web_hotspots_path },
      { group: "Exports, Files & Config", title: "Companion Issue Splitter", desc: "Spawn QA, Docs, or Follow-up companion issues from large active tickets", path: web_issue_splitter_path },
      { group: "Exports, Files & Config", title: "Milestone Summary", desc: "Compare completion rates, open counts, and overdue items across all sprints", path: web_milestone_summary_path },
      { group: "Exports, Files & Config", title: "Storage Quota Audit", desc: "Inspect Active Storage attachment counts, total MB used, and largest files", path: web_storage_audit_path },
      { group: "Exports, Files & Config", title: "Velocity Forecast Band", desc: "View min, average, max, and rolling 3-sprint velocity bands", path: web_velocity_band_path },
      { group: "Exports, Files & Config", title: "Priority Skew Audit", desc: "Detect priority inflation when over half of open issues are marked urgent", path: web_priority_skew_path },
      { group: "Exports, Files & Config", title: "Sprint Commitment Ratio", desc: "Measure sprint delivery reliability against committed scope", path: web_commitment_ratio_path },
      { group: "Exports, Files & Config", title: "Knowledge Silo Detector", desc: "Identify label areas concentrated on a single team member", path: web_silo_detector_path },
      { group: "Exports, Files & Config", title: "Overdue Escalation Digest", desc: "Bucket overdue issues by age and export a Markdown escalation report", path: web_overdue_digest_path },
      { group: "Exports, Files & Config", title: "Bulk Priority Tagger", desc: "Batch-assign priority levels to untagged open issues in one action", path: web_bulk_priority_path },
      { group: "Exports, Files & Config", title: "Activity Pulse Summary", desc: "Inspect event breakdowns and peak activity days over the last 30 days", path: web_activity_pulse_path },
      { group: "Exports, Files & Config", title: "Watcher Engagement Audit", desc: "Find high-priority blind spots with zero watchers and noisy closed issues", path: web_watcher_audit_path },
      { group: "Exports, Files & Config", title: "Weekend Release Risk Check", desc: "Evaluate current UTC release timing against open critical issues", path: web_weekend_risk_path },
      { group: "Exports, Files & Config", title: "Acceptance Criteria Audit", desc: "Check open issues for Given/When/Then specs or checklist subtasks", path: web_acceptance_audit_path },
      { group: "Exports, Files & Config", title: "Load Balance Index", desc: "Score workload fairness and spread across team members", path: web_load_balance_path },
      { group: "Exports, Files & Config", title: "Subtask Progress Tracker", desc: "Track checklist completion rates and highlight near-done issues", path: web_subtask_progress_path },
      { group: "Exports, Files & Config", title: "Comment Response SLA", desc: "Surface open issues waiting on a team reply beyond SLA hours", path: web_response_sla_path },
      { group: "Exports, Files & Config", title: "Orphaned Work Finder", desc: "Find completely unlinked issues and triage them into the active sprint", path: web_orphan_finder_path },
      { group: "Exports, Files & Config", title: "JSON Backup Exporter", desc: "Export full project structure, labels, subtasks, and issues as JSON", path: web_json_backup_path },
      { group: "Exports, Files & Config", title: "Quick Sprint Seeder", desc: "Create a new sprint and auto-seed top priority backlog issues", path: web_sprint_seeder_path },
      { group: "Exports, Files & Config", title: "Project Momentum Delta", desc: "Compare last 14 days throughput against the prior 14-day window", path: web_momentum_path },
      { group: "Exports, Files & Config", title: "Worklog Burn Analyzer", desc: "Aggregate logged hours by team member and top time-sink issues", path: web_worklog_burn_path },
      { group: "Exports, Files & Config", title: "Carryover Risk Predictor", desc: "Flag active sprint issues at risk of slipping past sprint end", path: web_carryover_risk_path },
      { group: "Exports, Files & Config", title: "Label Contrast Audit", desc: "Check label hex colors for readability and luminance contrast", path: web_label_contrast_path },
      { group: "Exports, Files & Config", title: "Due Date Crunch Radar", desc: "Spot upcoming deadline spikes where 3+ issues fall on the same day", path: web_crunch_radar_path },
      { group: "Exports, Files & Config", title: "Contributor Matrix", desc: "Unified view of team roles, open issues, comments, and logged hours", path: web_contributor_matrix_path },
      { group: "Exports, Files & Config", title: "Bulk Issue Sweep & Archive", desc: "Batch-archive stale low-priority issues directly to Done", path: web_bulk_archive_path },
      { group: "Exports, Files & Config", title: "Webhook Health Check", desc: "Audit project webhooks for HTTPS, active status, and signing secrets", path: web_webhook_health_path },
      { group: "Exports, Files & Config", title: "Executive Summary Card", desc: "One-page project health brief with downloadable Markdown export", path: web_exec_summary_path },
      { group: "Exports, Files & Config", title: "Sprint Goal Summary", desc: "Inspect active and planned sprint progress and unassigned work", path: web_sprint_summary_path },
      { group: "Exports, Files & Config", title: "Quick Issue Duplicator", desc: "Clone an existing issue with its labels and subtasks in one click", path: web_quick_clone_path },
      { group: "Exports, Files & Config", title: "Priority Capacity Heatmap", desc: "View per-member workload broken down by critical, high, medium, and low", path: web_capacity_heatmap_path },
      { group: "Exports, Files & Config", title: "Saved Filter Audit", desc: "Inspect shared vs private saved views across the project", path: web_filter_audit_path },
      { group: "Exports, Files & Config", title: "Team Access Matrix", desc: "Review team member roles and pending invitations", path: web_access_matrix_path },
      { group: "Exports, Files & Config", title: "Issue Aging Buckets", desc: "Bucket open issues into age bands from 0-3d up to 30+ days", path: web_aging_buckets_path },
      { group: "Exports, Files & Config", title: "Column Bottleneck Finder", desc: "Detect Kanban columns exceeding WIP limits and holding aging issues", path: web_column_bottleneck_path },
      { group: "Exports, Files & Config", title: "Issue Churn Audit", desc: "Spot open issues with excessive move or reassignment thrashing", path: web_issue_churn_path },
      { group: "Exports, Files & Config", title: "Mention Tracker", desc: "Scan recent comments for @mentions on active issues", path: web_mention_tracker_path },
      { group: "Exports, Files & Config", title: "Scope Stability Score", desc: "Score sprint scope stability 0-100 against mid-sprint additions", path: web_scope_stability_path },
      { group: "Exports, Files & Config", title: "Readiness Packet Export", desc: "Compile onboarding, deploy guard, and health grade into a Markdown packet", path: web_readiness_export_path },
      { group: "Exports, Files & Config", title: "Bulk Label Assigner", desc: "Apply a project label to multiple open issues in one action", path: web_bulk_label_path },
      { group: "Exports, Files & Config", title: "Spec Clarity Audit", desc: "Flag open issues with missing or overly short descriptions", path: web_spec_clarity_path },
      { group: "Exports, Files & Config", title: "Unassigned Sprint Scope", desc: "Measure unassigned open issue ratio across active and planned sprints", path: web_unassigned_scope_path },
      { group: "Exports, Files & Config", title: "Label Co-Occurrence", desc: "Discover label pairs most frequently applied together", path: web_label_pairs_path },
      { group: "Exports, Files & Config", title: "Priority Flow Alignment", desc: "Spot critical and high issues stalled in the first board column", path: web_flow_alignment_path },
      { group: "Exports, Files & Config", title: "Member Activity Balance", desc: "Compare 30-day activity event counts across team members", path: web_member_activity_path },
      { group: "Exports, Files & Config", title: "Quick Priority Escalator", desc: "Promote overdue or high-comment medium/low issues to high priority", path: web_quick_escalate_path },
      { group: "Exports, Files & Config", title: "Milestone Snapshot", desc: "View per-sprint done, remaining, and open critical issue counts", path: web_milestone_snapshot_path },
      { group: "Exports, Files & Config", title: "Workspace Config Health", desc: "Audit columns, labels, templates, sprints, and active webhooks", path: web_config_health_path },
      { group: "Exports, Files & Config", title: "Velocity Consistency", desc: "Score sprint throughput predictability across completed sprints", path: web_velocity_consistency_path },
      { group: "Exports, Files & Config", title: "Unlabeled Issue Sweep", desc: "Find open issues without labels and batch-tag them in one click", path: web_unlabeled_sweep_path },
      { group: "Exports, Files & Config", title: "Comment Leaderboard", desc: "Rank team members by comments posted over the last 30 days", path: web_comment_leaders_path },
      { group: "Exports, Files & Config", title: "Due Date Adherence", desc: "Measure what percentage of completed issues shipped on or before due date", path: web_due_adherence_path },
      { group: "Exports, Files & Config", title: "Template Prefix Coverage", desc: "Discover common [TAG] title prefixes that can become formal templates", path: web_prefix_coverage_path },
      { group: "Exports, Files & Config", title: "Blocker Chain Depth", desc: "Measure longest dependency chain depth across open issues", path: web_chain_depth_path },
      { group: "Exports, Files & Config", title: "Sprint Control Board", desc: "Start planned sprints or complete active sprints from one control board", path: web_sprint_control_path },
      { group: "Exports, Files & Config", title: "Health Trend Brief", desc: "Downloadable Markdown brief combining grade, momentum, and config score", path: web_health_brief_path },
      { group: "Exports, Files & Config", title: "Carryover Trend", desc: "Track incomplete issue carryover percentages across recent sprints", path: web_carryover_trend_path },
      { group: "Exports, Files & Config", title: "Workload Overload Alerts", desc: "Flag team members holding >=1.8x the team average open issue count", path: web_load_alerts_path },
      { group: "Exports, Files & Config", title: "Empty Checklist Audit", desc: "Find open high and critical issues with zero subtasks", path: web_empty_checklists_path },
      { group: "Exports, Files & Config", title: "Activity Timeline Export", desc: "Export the last 50 project activity events as a Markdown ledger", path: web_activity_export_path },
      { group: "Exports, Files & Config", title: "Label Priority Heatmap", desc: "View open issue counts per label broken down by priority", path: web_label_heatmap_path },
      { group: "Exports, Files & Config", title: "Sprint Start Readiness", desc: "Verify planned sprints have prioritized and assigned scope before starting", path: web_sprint_readiness_path },
      { group: "Exports, Files & Config", title: "Bulk Due-Date Setter", desc: "Assign a target due date to multiple undated open issues at once", path: web_bulk_due_date_path },
      { group: "Exports, Files & Config", title: "Project Completion ETA", desc: "Estimate weeks remaining to clear open backlog from 30d throughput", path: web_completion_eta_path },
      { group: "Exports, Files & Config", title: "Workspace Milestones & Badges", desc: "Track repository and project achievement milestones", path: web_repo_badges_path },
      { group: "Exports, Files & Config", title: "Velocity Moving Average", desc: "Compare 3-sprint and 5-sprint completed velocity averages", path: web_moving_avg_path },
      { group: "Exports, Files & Config", title: "Blocker Report Export", desc: "Export all active dependency blockers as a Markdown report", path: web_blocker_export_path },
      { group: "Exports, Files & Config", title: "High-Priority Alerts", desc: "Spot urgent issues missing an assignee or due date", path: web_high_alerts_path },
      { group: "Exports, Files & Config", title: "Label Color Palette", desc: "Browse all project labels grouped by color and issue count", path: web_label_palette_path },
      { group: "Exports, Files & Config", title: "Description Word Audit", desc: "Measure average spec word count and find empty descriptions", path: web_word_count_audit_path },
      { group: "Exports, Files & Config", title: "Workload Fairness Gauge", desc: "Check min/max workload fairness ratio across team members", path: web_fairness_gauge_path },
      { group: "Exports, Files & Config", title: "Bulk Priority Downgrader", desc: "Batch-downgrade stale high-priority issues to medium", path: web_bulk_downgrade_path },
      { group: "Exports, Files & Config", title: "Burndown Health Grade", desc: "Grade active or recent sprint completion on an A-F scale", path: web_burndown_grade_path },
      { group: "Exports, Files & Config", title: "Blocker Auto-Escalator", desc: "Promote low/medium blocker issues holding back downstream work", path: web_blocker_escalate_path },
      { group: "Exports, Files & Config", title: "Idle Member Radar", desc: "Identify team members with zero open issues and zero recent activity", path: web_idle_members_path },
      { group: "Exports, Files & Config", title: "Label Naming Audit", desc: "Check label names for consistent casing, length, and separators", path: web_label_naming_path },
      { group: "Exports, Files & Config", title: "Weekday Throughput", desc: "Discover which day of the week ships the most completed issues", path: web_weekday_throughput_path },
      { group: "Exports, Files & Config", title: "Subtask Bottlenecks", desc: "Find open issues with >=3 unchecked checklist items", path: web_subtask_bottlenecks_path },
      { group: "Exports, Files & Config", title: "Sprint Backlog Puller", desc: "Pull unscheduled high/critical backlog issues into the active sprint", path: web_sprint_pull_path },
      { group: "Exports, Files & Config", title: "Governance Summary Export", desc: "Download a Markdown report combining grade, SLA, config, and ETA", path: web_governance_export_path },
      { group: "Exports, Files & Config", title: "Stale Sprint Detector", desc: "Detect overdue active sprints and planned sprints idle for 14+ days", path: web_stale_sprints_path },
      { group: "Exports, Files & Config", title: "Orphaned Subtask Sweeper", desc: "Find completed issues with unchecked subtasks and resolve them", path: web_orphan_subtasks_path },
      { group: "Exports, Files & Config", title: "Priority Drift Monitor", desc: "Track recent priority escalations and downgrades to spot thrashing", path: web_priority_drift_path },
      { group: "Exports, Files & Config", title: "Comment Density & Silent Urgent", desc: "Measure comments per open issue and flag silent high/critical items", path: web_comment_ratio_path },
      { group: "Exports, Files & Config", title: "Sprint Velocity Forecast", desc: "Forecast next sprint capacity from the last 3 completed sprints", path: web_velocity_forecast_path },
      { group: "Exports, Files & Config", title: "Balanced Unassigned Assigner", desc: "Auto-assign unassigned open issues to the least-loaded team members", path: web_auto_assign_unassigned_path },
      { group: "Exports, Files & Config", title: "Due Date Cluster Map", desc: "Group open due dates into Overdue, This Week, Next Week, and Later", path: web_due_clusters_path },
      { group: "Exports, Files & Config", title: "Project Quick Digest", desc: "Generate and download a concise Markdown daily standup digest", path: web_quick_digest_path },
      { group: "Exports, Files & Config", title: "Backlog Staleness Age", desc: "Measure average and maximum age of unscheduled open backlog issues", path: web_backlog_age_path },
      { group: "Exports, Files & Config", title: "Sprint Scope Churn", desc: "Track recent moved and updated events inside the active sprint", path: web_sprint_churn_path },
      { group: "Exports, Files & Config", title: "Checklist Completion Rate", desc: "Audit subtask completion percentage across all open issues", path: web_checklist_completion_path },
      { group: "Exports, Files & Config", title: "Top Commenters Radar", desc: "Rank team members by recent comment volume and depth", path: web_top_commenters_path },
      { group: "Exports, Files & Config", title: "Unlinked Blocker Guard", desc: "Detect blocker keywords in issue text lacking formal dependency links", path: web_unlinked_blockers_path },
      { group: "Exports, Files & Config", title: "Zero-Worklog Active Issues", desc: "Find assigned open issues with no worklogs recorded yet", path: web_zero_worklog_path },
      { group: "Exports, Files & Config", title: "Critical Escalation Queue", desc: "Promote overdue high-priority open issues to critical in one click", path: web_critical_escalation_path },
      { group: "Exports, Files & Config", title: "Sprint Retrospective Export", desc: "Download a Markdown retrospective pack of completed vs carried-over work", path: web_retro_export_path },
      { group: "Exports, Files & Config", title: "Database & Schema Inspector", desc: "Inspect live PostgreSQL table row counts and index coverage", path: web_schema_inspector_path },
      { group: "Exports, Files & Config", title: "Security Posture Audit", desc: "Audit webhook HTTPS, admin hygiene, JWT secret, and reset token security", path: web_security_audit_path },
      { group: "Exports, Files & Config", title: "Background Queue Inspector", desc: "Monitor ActiveJob adapter and pending, failed, and completed jobs", path: web_queue_inspector_path },
      { group: "Exports, Files & Config", title: "Routes & Endpoints Explorer", desc: "Search all web and API v1 routes by path, controller, or HTTP verb", path: web_routes_explorer_path },
      { group: "Exports, Files & Config", title: "Runtime Diagnostics", desc: "Inspect environment, database adapter, storage backend, and process info", path: web_runtime_info_path },
      { group: "Exports, Files & Config", title: "Data Integrity Checker", desc: "Scan for orphaned issues, detached storage blobs, and expired invites", path: web_integrity_check_path },
      { group: "Exports, Files & Config", title: "Security Headers Inspector", desc: "Inspect default HTTP response security headers and filtered log params", path: web_headers_inspector_path },
      { group: "Exports, Files & Config", title: "Cache & Session Inspector", desc: "Measure cache store roundtrip latency and verify session backend", path: web_cache_inspector_path },
      { group: "Exports, Files & Config", title: "ActiveStorage Usage Inspector", desc: "Inspect total uploaded blobs, storage footprint, and largest files", path: web_storage_inspector_path },
      { group: "Exports, Files & Config", title: "JWT Token Decoder & Inspector", desc: "Decode and verify JWT bearer tokens, claims, and expiry timestamps", path: web_jwt_inspector_path },
      { group: "Exports, Files & Config", title: "Technical & Ops Dossier", desc: "Download a Markdown engineering dossier of runtime, schema, security, and cache", path: web_tech_dossier_path },
      { group: "Diagnostics & Runtime", title: "DB Query Benchmark", desc: "Run safe read-only query micro-benchmarks with millisecond timings", path: web_db_benchmark_path },
      { group: "Security & Audit", title: "Crypto & Token Diagnostics", desc: "Inspect OpenSSL, BCrypt cost factor, and generate 256-bit secrets", path: web_crypto_check_path },
      { group: "Diagnostics & Runtime", title: "Environment Readiness Checklist", desc: "Verify database, secret key base, ActionCable, and ActiveJob config", path: web_env_checklist_path },
      { group: "Exports, Files & Config", title: "OpenAPI Spec Summary", desc: "Inspect documented API paths and operation counts from Swagger YAML", path: web_openapi_summary_path },
      { group: "Security & Audit", title: "Webhook Signature Playground", desc: "Compute HMAC-SHA256 webhook signatures for any JSON payload and secret", path: web_webhook_playground_path },
      { group: "Security & Audit", title: "SLA Breach Scanner", desc: "Detect high and critical open issues exceeding stale update thresholds", path: web_sla_breach_scan_path },
      { group: "Diagnostics & Runtime", title: "Database Table Statistics", desc: "Inspect all database tables, column counts, and exact row counts", path: web_db_table_stats_path },
      { group: "Exports, Files & Config", title: "JSON Payload Validator", desc: "Validate, inspect root structure, and pretty-print JSON payloads", path: web_json_validator_path },
      { group: "Security & Audit", title: "Password Entropy Estimator", desc: "Measure password bit-entropy and character pool strength in-memory", path: web_password_audit_path },
      { group: "Exports, Files & Config", title: "Regex Pattern Tester", desc: "Test regular expressions against sample text and inspect captures", path: web_regex_tester_path },
      { group: "Exports, Files & Config", title: "Base64 & URL Encoder", desc: "Encode and decode Base64, URL-safe Base64, and URL-encoded strings", path: web_encoding_tool_path },
      { group: "Security & Audit", title: "UUID & API Key Generator", desc: "Generate batches of UUIDv4 identifiers and prefixed API keys", path: web_id_generator_path },
      { group: "Diagnostics & Runtime", title: "DB Index & FK Auditor", desc: "Check foreign key columns across all tables for covering indexes", path: web_db_index_audit_path },
      { group: "Diagnostics & Runtime", title: "Cron Schedule Explainer", desc: "Parse and validate 5-field cron expressions into readable schedules", path: web_cron_helper_path },
      { group: "Security & Audit", title: "Hash & Checksum Generator", desc: "Compute SHA-256, SHA-512, SHA-1, and MD5 digests for any input", path: web_hash_tool_path },
      { group: "Exports, Files & Config", title: "HTTP Status Code Reference", desc: "Search standard HTTP status codes and API usage conventions", path: web_http_codes_path },
      { group: "Diagnostics & Runtime", title: "Timestamp & Epoch Converter", desc: "Convert Unix epoch seconds/millis and ISO-8601 timestamps", path: web_epoch_tool_path },
      { group: "Exports, Files & Config", title: "URL & Query String Parser", desc: "Inspect URL scheme, host, port, path, and decoded query parameters", path: web_url_inspector_path },
      { group: "Security & Audit", title: "Color Contrast & WCAG Checker", desc: "Check WCAG AA/AAA contrast ratios for label and theme colors", path: web_contrast_check_path },
      { group: "Diagnostics & Runtime", title: "CIDR & IP Subnet Calculator", desc: "Calculate IPv4 network, broadcast, netmask, and usable host counts", path: web_subnet_calc_path },
      { group: "Exports, Files & Config", title: "CSV to JSON Converter", desc: "Convert CSV tables with headers into formatted JSON arrays", path: web_csv_json_tool_path },
      { group: "Exports, Files & Config", title: "Text & Payload Diff Checker", desc: "Compare two text blocks line-by-line for added or removed lines", path: web_diff_tool_path },
      { group: "Exports, Files & Config", title: "MIME Type & Extension Lookup", desc: "Search standard file extensions and MIME content types", path: web_mime_lookup_path },
      { group: "Exports, Files & Config", title: "Slug & Branch Name Generator", desc: "Convert issue titles into URL slugs, branch names, and case variants", path: web_slug_tool_path },
      { group: "Diagnostics & Runtime", title: "SQL EXPLAIN Plan Inspector", desc: "Inspect PostgreSQL query execution plans for preset workspace queries", path: web_query_explain_path },
      { group: "Exports, Files & Config", title: "Markdown to HTML Previewer", desc: "Render Markdown snippets into sanitized HTML preview and source", path: web_markdown_preview_path },
      { group: "Exports, Files & Config", title: "YAML to JSON Converter", desc: "Parse YAML configuration into formatted JSON output", path: web_yaml_json_tool_path },
      { group: "Security & Audit", title: "Email Address Linter", desc: "Validate email syntax, normalize casing, and detect disposable domains", path: web_email_lint_path },
      { group: "Diagnostics & Runtime", title: "SemVer Bump Calculator", desc: "Compute next patch, minor, major versions, and git release tags", path: web_semver_tool_path },
      { group: "Security & Audit", title: "HTTP Security & CORS Headers", desc: "Generate CSP, HSTS, X-Frame-Options, and CORS header presets", path: web_cors_headers_path },
      { group: "Security & Audit", title: "JWT Payload Builder & Signer", desc: "Mint signed HS256 Bearer tokens with custom TTL for API testing", path: web_jwt_builder_path },
      { group: "Exports, Files & Config", title: "JSON to YAML Converter", desc: "Convert formatted JSON payloads into YAML configuration", path: web_json_yaml_tool_path },
      { group: "Exports, Files & Config", title: "Unicode Codepoint Inspector", desc: "Inspect character counts, UTF-8 byte lengths, and hex codepoints", path: web_char_inspector_path },
      { group: "Diagnostics & Runtime", title: "Database Schema DDL Exporter", desc: "Export live SQL CREATE TABLE DDL statements for all tables", path: web_schema_ddl_path },
      { group: "Diagnostics & Runtime", title: "Rate Limit & Quota Estimator", desc: "Calculate RPS, RPM, and 24-hour capacity from request quotas", path: web_rate_calc_path },
      { group: "Diagnostics & Runtime", title: "Database Migration History", desc: "Inspect applied schema migration versions and total count", path: web_migrations_view_path },
      { group: "Exports, Files & Config", title: "JSON Key Flattener", desc: "Flatten nested JSON objects into dot-notation paths for debugging", path: web_json_flatten_path },
      { group: "Security & Audit", title: "Key Fingerprint Formatter", desc: "Compute SHA-256 and MD5 colon fingerprints for keys or secrets", path: web_key_fingerprint_path },
      { group: "Exports, Files & Config", title: "XML Payload Validator", desc: "Check XML well-formedness, root element name, and element count", path: web_xml_validator_path },
      { group: "Security & Audit", title: "Basic Auth Header Builder", desc: "Encode username/password credentials into Authorization Basic headers", path: web_basic_auth_tool_path },
      { group: "Diagnostics & Runtime", title: "DB Connection Pool Inspector", desc: "Inspect live database pool size, busy, idle, and waiting connections", path: web_pool_inspector_path },
      { group: "Exports, Files & Config", title: "Markdown Table Generator", desc: "Convert comma-separated rows into aligned Markdown tables", path: web_md_table_tool_path },
      { group: "Exports, Files & Config", title: "Hex / RGB / HSL Converter", desc: "Convert hex color codes to CSS RGB and HSL with a live swatch", path: web_color_converter_path },
      { group: "Security & Audit", title: "JWT Claims & Expiry Simulator", desc: "Simulate iat, nbf, and exp Unix claims for any JWT TTL window", path: web_jwt_claims_path },
      { group: "Exports, Files & Config", title: "HTTP Query String Builder", desc: "Encode key=value pairs into clean URL query strings", path: web_query_builder_path },
      { group: "Security & Audit", title: "Environment Secret Redactor", desc: "Mask sensitive keys and secrets in .env blocks before sharing", path: web_env_redactor_path },
      { group: "Exports, Files & Config", title: "JSON Array Deduplicator", desc: "Remove duplicate items from JSON arrays and count removals", path: web_json_dedupe_path },
      { group: "Diagnostics & Runtime", title: "IPv4 / IPv6 Address Classifier", desc: "Classify IP address family, private/loopback status, and integer value", path: web_ip_classifier_path },
      { group: "Diagnostics & Runtime", title: "Log Severity Analyzer", desc: "Count ERROR, WARN, INFO, and DEBUG lines in pasted log snippets", path: web_log_analyzer_path },
      { group: "Exports, Files & Config", title: "HTTP cURL Command Builder", desc: "Build ready-to-run cURL commands with method, Bearer token, and body", path: web_curl_builder_path },
      { group: "Diagnostics & Runtime", title: "Table Column & Default Inspector", desc: "Inspect SQL column types, nullability, and default values per table", path: web_column_defaults_path },
      { group: "Exports, Files & Config", title: "JSON Key Sorter & Canonicalizer", desc: "Sort JSON keys alphabetically for deterministic diffs and hashing", path: web_json_canonical_path },
      { group: "Exports, Files & Config", title: "Text Metrics & Reading Time", desc: "Count characters, words, lines, and reading time for specs", path: web_text_metrics_path },
      { group: "Security & Audit", title: "Connection String (DSN) Parser", desc: "Parse database/service DSN URLs while automatically masking passwords", path: web_dsn_parser_path },
      { group: "Diagnostics & Runtime", title: "User-Agent & Client Parser", desc: "Identify client browser/CLI, OS platform, and bot signature from UA strings", path: web_ua_inspector_path },
      { group: "Diagnostics & Runtime", title: "Database Index Catalog", desc: "List all database indexes, indexed columns, and uniqueness flags", path: web_index_list_path },
      { group: "Exports, Files & Config", title: "JSON to CSV Converter", desc: "Convert JSON arrays of objects into CSV rows with headers", path: web_json_csv_tool_path },
      { group: "Security & Audit", title: "UUID Version & Variant Inspector", desc: "Validate UUIDs and inspect RFC 4122 version and canonical format", path: web_uuid_inspector_path },
      { group: "Exports, Files & Config", title: "Markdown Outline Extractor", desc: "Extract headings and links from Markdown documents", path: web_md_outline_path },
      { group: "Diagnostics & Runtime", title: "HTTP Cache-Control Builder", desc: "Compose public/private, max-age, and stale-while-revalidate headers", path: web_cache_header_tool_path },
      { group: "Diagnostics & Runtime", title: "Database Foreign Key Map", desc: "Inspect all foreign-key constraints across database tables", path: web_fk_map_path },
      { group: "Exports, Files & Config", title: "JSON Schema Type Inferrer", desc: "Infer Draft-07 JSON Schema properties from any sample JSON object", path: web_json_schema_infer_path },
      { group: "Diagnostics & Runtime", title: "Hex & Binary Bitwise Inspector", desc: "Convert decimal, hex, and binary integers with bit-length output", path: web_bitwise_tool_path },
      { group: "Security & Audit", title: "SLA Business-Hours Estimator", desc: "Estimate Mon-Fri target completion dates from SLA hour budgets", path: web_sla_hours_tool_path },
      { group: "Diagnostics & Runtime", title: "Subsystem Latency Benchmarker", desc: "Measure in-process database and subsystem probe latencies", path: web_endpoint_bench_path },
      { group: "Exports, Files & Config", title: "CSV Column Profiler", desc: "Inspect non-empty and unique value counts per CSV column", path: web_csv_profiler_path },
      { group: "Exports, Files & Config", title: "JSON Object Diff Calculator", desc: "Compare two JSON objects for added, removed, and changed keys", path: web_json_diff_tool_path },
      { group: "Security & Audit", title: "Policy Token Generator", desc: "Generate cryptographic tokens in alphanumeric, hex, or URL-safe mode", path: web_token_policy_gen_path },
      { group: "Diagnostics & Runtime", title: "Duration & Interval Calculator", desc: "Compute exact seconds, minutes, hours, and days between timestamps", path: web_duration_calc_path },
      { group: "Diagnostics & Runtime", title: "Retry Backoff Simulator", desc: "Simulate exponential backoff webhook retry delays with cap", path: web_backoff_sim_path },
      { group: "Diagnostics & Runtime", title: "Database Row Snapshot", desc: "Capture a JSON snapshot of live row counts across all tables", path: web_table_snapshot_path },
      { group: "Exports, Files & Config", title: "JSON Array Field Plucker", desc: "Extract a specific key across every object in a JSON array", path: web_json_pluck_path },
      { group: "Exports, Files & Config", title: "Data-URI Base64 Encoder", desc: "Encode text, JSON, or SVG snippets into base64 data URIs", path: web_data_uri_tool_path },
      { group: "Exports, Files & Config", title: "SQL WHERE IN Formatter", desc: "Format lists of IDs or strings into SQL IN (...) clauses", path: web_sql_in_tool_path },
      { group: "Security & Audit", title: "HMAC Multi-Algo Signer", desc: "Compute HMAC-SHA256, SHA384, and SHA512 signatures for payloads", path: web_hmac_tool_path },
      { group: "Diagnostics & Runtime", title: "Primary Key Inspector", desc: "List primary key columns and SQL types for all tables", path: web_pk_inspector_path },
      { group: "Exports, Files & Config", title: "JSON Null & Empty Auditor", desc: "Count null values and empty strings inside JSON payloads", path: web_json_null_audit_path },
      { group: "Exports, Files & Config", title: "Regex Escape & Literalizer", desc: "Escape special regex characters into safe literal and anchored patterns", path: web_regex_escape_path },
      { group: "Diagnostics & Runtime", title: "ISO Week & Quarter Calc", desc: "Compute ISO week number, calendar quarter, and leap-year status", path: web_calendar_calc_path },
      { group: "Exports, Files & Config", title: "Pagination Link Header Builder", desc: "Generate RFC 8288 Link headers for paginated API endpoints", path: web_link_header_tool_path },
      { group: "Diagnostics & Runtime", title: "Column Type Distribution", desc: "Summarize SQL column type distribution across all tables", path: web_type_dist_path },
      { group: "Exports, Files & Config", title: "JSON Array Group-By Counter", desc: "Group JSON array objects by any key and count occurrences", path: web_json_groupby_path },
      { group: "Exports, Files & Config", title: "Batch Unique Slug Generator", desc: "Generate collision-free URL slugs from multi-line title lists", path: web_slug_batch_tool_path },
      { group: "Security & Audit", title: "Color Shade & Tint Generator", desc: "Generate lighter tints and darker shades for any 6-digit hex color", path: web_color_shades_path },
      { group: "Security & Audit", title: "Content-Security-Policy Builder", desc: "Compose CSP directives into a ready-to-use HTTP security header", path: web_csp_builder_path },
      { group: "Diagnostics & Runtime", title: "Nullable Columns Auditor", desc: "Scan database tables for nullable columns missing NOT NULL", path: web_nullable_audit_path },
      { group: "Exports, Files & Config", title: "JSON Minifier", desc: "Minify pretty JSON payloads and calculate byte savings", path: web_json_minify_path },
      { group: "Exports, Files & Config", title: "URL Path Segment Splitter", desc: "Split any URL path into indexed segments, depth, and extension", path: web_path_splitter_path },
      { group: "Diagnostics & Runtime", title: "Millisecond Stopwatch Diff", desc: "Compute exact ms, seconds, and minutes between epoch ms timestamps", path: web_ms_diff_tool_path },
      { group: "Security & Audit", title: "HSTS Header Builder", desc: "Configure Strict-Transport-Security max-age, includeSubDomains, and preload", path: web_hsts_builder_path },
      { group: "Diagnostics & Runtime", title: "Timestamp Columns Auditor", desc: "Verify created_at and updated_at audit columns across all tables", path: web_timestamp_audit_path },
      { group: "Exports, Files & Config", title: "JSON Array Sorter", desc: "Sort JSON arrays ascending or descending with clean formatting", path: web_json_sort_tool_path },
      { group: "Exports, Files & Config", title: "URL Domain Extractor", desc: "Extract scheme, subdomain, root domain, TLD, and port from URLs", path: web_domain_parser_path },
      { group: "Security & Audit", title: "Prefixed ID Batch Generator", desc: "Generate batches of prefixed random identifiers for fixtures and APIs", path: web_uuid_batch_tool_path },
      { group: "Security & Audit", title: "Referrer & Permissions Policy Builder", desc: "Generate Referrer-Policy and Permissions-Policy HTTP security headers", path: web_referrer_policy_tool_path },
      { group: "Database & Schema", title: "Table Naming Auditor", desc: "Audit database table names for snake_case conventions and length", path: web_table_naming_audit_path },
      { group: "Developer Utilities", title: "JSON Key Remapper", desc: "Rename a specified key across a JSON object or array of objects", path: web_json_remap_path },
      { group: "Developer Utilities", title: "Markdown Stats Analyzer", desc: "Count lines, headings, list items, code fences, and links in Markdown", path: web_md_stats_path },
      { group: "Developer Utilities", title: "Month Bounds Calculator", desc: "Compute start-of-month, end-of-month, and business days for YYYY-MM", path: web_month_bounds_path },
      { group: "Security & Audit", title: "CSP Header Builder", desc: "Build Content-Security-Policy HTTP headers for safe browser execution", path: web_csp_header_tool_path },
      { group: "Database & Schema", title: "Foreign Key Auditor", desc: "Inspect all database foreign keys, target tables, and delete rules", path: web_foreign_key_audit_path },
      { group: "Developer Utilities", title: "JSON Depth Analyzer", desc: "Measure maximum nesting depth, total keys, and arrays in JSON payloads", path: web_json_depth_tool_path },
      { group: "Developer Utilities", title: "Slugify Batch Tool", desc: "Convert multi-line titles into URL-safe lowercase kebab-case slugs", path: web_slugify_batch_path },
      { group: "Developer Utilities", title: "Quarter Bounds Calculator", desc: "Compute start, end, total days, and business days for YYYY-Q1..Q4", path: web_quarter_bounds_path },
      { group: "Security & Audit", title: "CORS Header Builder", desc: "Generate Access-Control-Allow-* HTTP headers for cross-origin APIs", path: web_cors_header_tool_path },
      { group: "Database & Schema", title: "Primary Key Auditor", desc: "Inspect primary key columns and coverage across all database tables", path: web_primary_key_audit_path },
      { group: "Developer Utilities", title: "YAML Syntax Validator", desc: "Validate YAML syntax and inspect top-level configuration keys", path: web_yaml_validator_path },
      { group: "Developer Utilities", title: "Base64 Codec Tool", desc: "Encode and decode UTF-8 text payloads using strict Base64", path: web_base64_tool_path },
      { group: "Developer Utilities", title: "ISO Week Number Calculator", desc: "Compute ISO-8601 week number, ISO year, day of year, and quarter", path: web_week_number_tool_path },
      { group: "Security & Audit", title: "Cache-Control Header Builder", desc: "Generate Cache-Control HTTP headers with max-age and stale-while-revalidate", path: web_cache_control_tool_path },
      { group: "Database & Schema", title: "Column Nullability Auditor", desc: "Audit NOT NULL vs nullable column counts across all database tables", path: web_nullability_audit_path },
      { group: "Developer Utilities", title: "Hex Color Converter", desc: "Convert 6-digit hex colors to RGB values and relative luminance", path: web_hex_color_tool_path },
      { group: "Developer Utilities", title: "Word Frequency Analyzer", desc: "Rank case-insensitive word frequencies across text or Markdown", path: web_word_frequency_tool_path },
      { group: "Developer Utilities", title: "Leap Year Checker", desc: "Check leap year status, total days in year, and next leap year", path: web_leap_year_tool_path },
      { group: "Security & Audit", title: "Browser Isolation Header Tool", desc: "Generate X-Content-Type-Options, X-Frame-Options, and COOP headers", path: web_nosniff_header_tool_path },
      { group: "Database & Schema", title: "Index Coverage Auditor", desc: "Inspect index counts and unique index coverage across all tables", path: web_index_coverage_audit_path },
      { group: "Developer Utilities", title: "URL Query String Parser", desc: "Decode URL query parameters and produce a sorted normalized query", path: web_query_string_tool_path },
      { group: "Developer Utilities", title: "Line Ending Normalizer", desc: "Count CRLF/LF endings and normalize multi-line text to LF or CRLF", path: web_line_ending_tool_path },
      { group: "Developer Utilities", title: "Epoch Duration Formatter", desc: "Convert raw seconds into human-readable durations and milliseconds", path: web_epoch_duration_tool_path },
      { group: "Security & Audit", title: "robots.txt Generator", desc: "Generate crawler robots.txt policies with disallow rules and sitemap", path: web_robots_txt_tool_path },
      { group: "Database & Schema", title: "Schema Version Checker", desc: "Inspect applied database migration counts and latest schema version", path: web_schema_version_audit_path },
      { group: "Developer Utilities", title: "CSV Header Inspector", desc: "Inspect CSV column headers, row counts, and duplicate header names", path: web_csv_header_tool_path },
      { group: "Developer Utilities", title: "Text Case Converter", desc: "Convert identifiers between snake_case, kebab-case, PascalCase, and camelCase", path: web_text_case_tool_path },
      { group: "Developer Utilities", title: "Timezone Offset Checker", desc: "Check UTC offset, DST status, and ISO-8601 timestamp for any time zone", path: web_timezone_offset_tool_path },
      { group: "Security & Audit", title: "Sitemap XML Generator", desc: "Generate valid sitemap.xml urlset markup from URL lists", path: web_sitemap_xml_tool_path },
      { group: "Database & Schema", title: "Table Row Estimator", desc: "Inspect row counts across all 10 core application tables", path: web_table_row_audit_path },
      { group: "Developer Utilities", title: "Regex Tester Tool", desc: "Test regular expression patterns and inspect capture groups", path: web_regex_tester_tool_path },
      { group: "Security & Audit", title: "Hash Digest Generator", desc: "Compute SHA-256, SHA-512, and MD5 digests for text payloads", path: web_hash_digest_tool_path },
      { group: "Developer Utilities", title: "IPv4 CIDR Range Calculator", desc: "Calculate first IP, last IP, and address count for IPv4 CIDR blocks", path: web_cidr_range_tool_path },
      { group: "Security & Audit", title: "TLS & Cross-Domain Header Tool", desc: "Generate Strict-Transport-Security and cross-domain policy headers", path: web_tls_header_tool_path },
      { group: "Database & Schema", title: "Column Type Auditor", desc: "Aggregate column data types and counts across all database tables", path: web_column_type_audit_path },
      { group: "Security & Audit", title: "UUID v4 Generator", desc: "Generate batches of RFC-4122 v4 UUIDs with optional uppercase formatting", path: web_uuid_v4_tool_path },
      { group: "Developer Utilities", title: "JSON Pretty Formatter", desc: "Format JSON payloads with configurable 2-space or 4-space indentation", path: web_json_pretty_tool_path },
      { group: "Developer Utilities", title: "SemVer Comparator", desc: "Compare two semantic versions (MAJOR.MINOR.PATCH) for ordering", path: web_semver_compare_tool_path }
    ]

    filtered = if @query.present?
      catalog.select { |c| c[:title].downcase.include?(@query) || c[:desc].downcase.include?(@query) || c[:group].downcase.include?(@query) }
    else
      catalog
    end
    @grouped_commands = filtered.group_by { |c| c[:group] }
  end

  def completed
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    @done_column = columns.last
    @first_column = columns.first
    @sprints = current_project.sprints.order(created_at: :desc)
    @team_users = current_team ? current_team.users.order(:name) : []
    @query = params[:q].to_s.strip
    @sprint_filter = params[:sprint_id].to_s.strip
    @assignee_filter = params[:assignee_id].to_s.strip

    if @done_column
      scope = @done_column.issues.includes(:assignee, :sprint, :labels).reorder(updated_at: :desc)
      scope = scope.where("issues.title ILIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%") if @query.present?
      scope = scope.where(sprint_id: @sprint_filter) if @sprint_filter.present?
      scope = scope.where(assignee_id: @assignee_filter) if @assignee_filter.present?
      @completed_issues = scope
    else
      @completed_issues = []
    end
  end

  def reopen_completed
    return redirect_to web_completed_path, alert: "Select a project first." unless current_project

    columns = current_project.columns.order(:position).to_a
    return redirect_to web_completed_path, alert: "Create at least two columns first." if columns.size < 2

    issue = current_project.issues.find(params[:id])
    from_name = issue.column.name
    target = columns.first
    issue.update!(column: target)
    issue.record_activity!(user: current_user, action: "moved", metadata: { from: from_name, to: target.name, reopened: true })
    redirect_to web_completed_path, notice: "Reopened Issue ##{issue.id} into #{target.name}."
  end

  def export_completed_csv
    return redirect_to web_completed_path, alert: "Select a project first." unless current_project

    done_col = current_project.columns.order(:position).last
    items = done_col ? done_col.issues.includes(:assignee, :sprint, :labels).reorder(updated_at: :desc) : []
    rows = items.map do |i|
      [ i.id, i.title, i.priority, i.assignee&.name, i.sprint&.name, i.labels.map(&:name).join("|"), i.updated_at.iso8601 ]
    end
    csv_data = CsvBuilder.generate(
      headers: %w[id title priority assignee sprint labels completed_at],
      rows: rows
    )
    send_data csv_data,
              filename: "#{current_project.name.parameterize}-completed-#{Date.current}.csv",
              type: "text/csv; charset=utf-8"
  end

  def export_completed_md
    return redirect_to web_completed_path, alert: "Select a project first." unless current_project

    done_col = current_project.columns.order(:position).last
    items = done_col ? done_col.issues.includes(:assignee).reorder(updated_at: :desc) : []
    lines = [ "# Completed Archive: #{current_project.name} (#{items.size})", "" ]
    items.each { |i| lines << "- [x] **##{i.id} #{i.title}** [#{i.priority}] (#{i.assignee&.name || 'Unassigned'})" }
    send_data lines.join("\n"), filename: "#{current_project.name.parameterize.presence || 'project'}-completed.md", type: "text/markdown; charset=utf-8"
  end

  def invitations
    @my_invitations = TeamInvitation.pending
                                    .where("LOWER(email) = ?", current_user.email.downcase)
                                    .includes(:team, :invited_by)
                                    .order(created_at: :desc)
  end

  def decline_invitation
    inv = TeamInvitation.pending
                        .where("LOWER(email) = ?", current_user.email.downcase)
                        .find(params[:id])
    team_name = inv.team.name
    inv.destroy
    redirect_to web_invitations_path, notice: "Declined invitation to '#{team_name}'."
  end

  def compare
    return unless current_project

    @project_issues = current_project.issues
                                     .includes(:column, :assignee, :sprint, :labels, :subtasks, :comments, :worklogs)
                                     .reorder(id: :desc)
                                     .to_a
    @left = params[:left_id].present? ? @project_issues.find { |i| i.id == params[:left_id].to_i } : @project_issues[0]
    @right = params[:right_id].present? ? @project_issues.find { |i| i.id == params[:right_id].to_i } : @project_issues[1]
  end

  def merge_issues
    return redirect_to web_compare_path, alert: "Select a project first." unless current_project

    primary = current_project.issues.find(params[:primary_id])
    secondary = current_project.issues.find(params[:secondary_id])
    return redirect_to web_compare_path(left_id: primary.id, right_id: secondary.id), alert: "Choose two different issues to merge." if primary.id == secondary.id

    done_col = current_project.columns.order(:position).last

    ActiveRecord::Base.transaction do
      secondary.labels.each { |lbl| primary.issue_labels.find_or_create_by!(label: lbl) }
      base_pos = primary.subtasks.count
      secondary.subtasks.each_with_index do |st, idx|
        primary.subtasks.create!(title: st.title, completed: st.completed?, position: base_pos + idx + 1)
      end
      secondary.worklogs.update_all(issue_id: primary.id)
      if secondary.description.present?
        merged_desc = [ primary.description.presence, "Merged from ##{secondary.id} (#{secondary.title}):\n#{secondary.description}" ].compact.join("\n\n")
        primary.update!(description: merged_desc)
      end
      primary.comments.create!(user: current_user, body: "Merged Issue ##{secondary.id} (#{secondary.title}) into this issue.")
      if done_col
        from_col = secondary.column.name
        secondary.update!(column: done_col)
        secondary.record_activity!(user: current_user, action: "moved", metadata: { from: from_col, to: done_col.name, merged_into: primary.id })
      end
    end

    redirect_to web_issue_path(primary), notice: "Merged Issue ##{secondary.id} into ##{primary.id}!"
  end

  def critical_path
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    deps = IssueDependency.joins(issue: :column)
                          .where(columns: { project_id: current_project.id })
                          .includes(issue: :column, blocker: [ :column, :assignee ])
                          .to_a

    downstream_map = Hash.new { |h, k| h[k] = [] }
    issue_lookup = {}
    deps.each do |d|
      downstream_map[d.blocker_id] << d.issue_id
      issue_lookup[d.blocker_id] = d.blocker
      issue_lookup[d.issue_id] = d.issue
    end

    @critical_nodes = downstream_map.keys.map do |blocker_id|
      blocker = issue_lookup[blocker_id]
      visited = Set.new
      queue = downstream_map[blocker_id].dup
      while (curr = queue.shift)
        next if visited.include?(curr)

        visited.add(curr)
        queue.concat(downstream_map[curr])
      end
      direct = downstream_map[blocker_id].uniq.filter_map { |id| issue_lookup[id] }
      resolved = done_col_id && blocker.column_id == done_col_id
      { blocker: blocker, direct: direct, transitive_count: visited.size, resolved: resolved }
    end.sort_by { |n| [ n[:resolved] ? 1 : 0, -n[:transitive_count], -n[:direct].size ] }
  end

  def member_spotlight
    return redirect_to web_directory_path, alert: "Select a team first." unless current_team

    @membership = current_team.team_members.includes(user: { avatar_attachment: :blob }).find_by!(user_id: params[:id])
    @member = @membership.user
    team_project_ids = current_team.projects.select(:id)

    @assigned_issues = Issue.joins(:column)
                            .where(columns: { project_id: team_project_ids }, assignee_id: @member.id)
                            .includes(column: :project)
                            .by_severity
    @recent_comments = Comment.joins(issue: :column)
                              .where(columns: { project_id: team_project_ids }, user_id: @member.id)
                              .includes(issue: { column: :project })
                              .order(created_at: :desc)
                              .limit(15)
    @recent_worklogs = Worklog.joins(issue: :column)
                              .where(columns: { project_id: team_project_ids }, user_id: @member.id)
                              .includes(:issue)
                              .recent
                              .limit(15)
    @minutes_30d = Worklog.joins(issue: :column)
                          .where(columns: { project_id: team_project_ids }, user_id: @member.id, logged_at: 30.days.ago..Time.current)
                          .sum(:minutes)
  end

  EMAIL_TEMPLATES = [
    { key: "issue_assigned", label: "Issue Assigned", desc: "Sent when a team member is assigned to an issue" },
    { key: "comment_added", label: "New Comment", desc: "Sent when a new discussion comment is posted" },
    { key: "team_invitation", label: "Team Invitation", desc: "Sent with an invite token and role details" },
    { key: "deadline_reminder", label: "Deadline Alert", desc: "Sent for upcoming or overdue issue deadlines" },
    { key: "weekly_digest", label: "Weekly Digest", desc: "7-day executive summary of project progress" }
  ].freeze

  def emails
    @templates_list = EMAIL_TEMPLATES
    valid_keys = EMAIL_TEMPLATES.map { |t| t[:key] }
    @template_key = valid_keys.include?(params[:template]) ? params[:template] : "issue_assigned"
    @smtp_ready = ENV["GMAIL_USERNAME"].present? && ENV["GMAIL_PASSWORD"].present?
    @sender_address = ENV["GMAIL_USERNAME"].presence || "notifications@bugtrackr.local"

    message = build_sample_email(@template_key)
    @mail_subject = message.subject
    @mail_to = Array(message.to).join(", ")
    @preview_html = message.html_part ? message.html_part.body.decoded : message.body.decoded
    @preview_text = message.text_part ? message.text_part.body.decoded : ""
  end

  def send_test_email
    valid_keys = EMAIL_TEMPLATES.map { |t| t[:key] }
    template_key = valid_keys.include?(params[:template]) ? params[:template] : "issue_assigned"

    unless ENV["GMAIL_USERNAME"].present? && ENV["GMAIL_PASSWORD"].present?
      return redirect_to web_emails_path(template: template_key),
                         alert: "SMTP credentials are not configured yet. Set GMAIL_USERNAME and GMAIL_PASSWORD to enable live email delivery."
    end

    recipient = params[:recipient_email].to_s.strip.presence || current_user.email
    message = build_sample_email(template_key)
    message.to = recipient
    message.deliver_now
    redirect_to web_emails_path(template: template_key), notice: "Sent '#{template_key.humanize}' test email to #{recipient}!"
  rescue StandardError => e
    redirect_to web_emails_path(template: template_key), alert: "Email delivery failed: #{e.message}"
  end

  def audit_log
    return unless current_team

    @team_projects = current_team.projects.order(:name)
    @team_users = current_team.users.order(:name)
    @action_filter = Activity::ACTIONS.include?(params[:action_type]) ? params[:action_type] : ""
    @actor_filter = params[:actor_id].to_s.strip
    @project_filter = params[:scope_project_id].to_s.strip
    @query = params[:q].to_s.strip

    scope = filtered_audit_scope
    @action_counts = scope.reorder(nil).group(:action).count
    @activities = scope.limit(150)
  end

  def export_audit_csv
    return redirect_to web_audit_log_path, alert: "Select a team first." unless current_team

    records = filtered_audit_scope.limit(1000)
    headers = %w[id timestamp actor_name actor_email action project issue_id issue_title details]
    rows = records.map do |a|
      meta = (a.metadata || {}).map { |k, v| "#{k}=#{v}" }.join("; ")
      [
        a.id,
        a.created_at.iso8601,
        a.user.name,
        a.user.email,
        a.action,
        a.issue.column.project.name,
        a.issue_id,
        a.issue.title,
        meta
      ]
    end
    csv_data = CsvBuilder.generate(headers: headers, rows: rows)
    send_data csv_data, filename: "team-#{current_team.id}-audit-log.csv", type: "text/csv; charset=utf-8"
  end

  def risks
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    open_issues = current_project.issues.includes(:column, :assignee, :labels).to_a
    open_issues.reject! { |i| done_col_id && i.column_id == done_col_id }

    deps = IssueDependency.joins(issue: :column)
                          .where(columns: { project_id: current_project.id })
                          .includes(:blocker)
                          .to_a
    unresolved_blockers_by_issue = Hash.new(0)
    blocking_count_by_issue = Hash.new(0)
    deps.each do |d|
      blocker_open = !(done_col_id && d.blocker.column_id == done_col_id)
      unresolved_blockers_by_issue[d.issue_id] += 1 if blocker_open
      blocking_count_by_issue[d.blocker_id] += 1
    end

    @risk_rows = open_issues.map do |issue|
      score_issue_risk(
        issue,
        blocked_by: unresolved_blockers_by_issue[issue.id],
        blocking_others: blocking_count_by_issue[issue.id]
      )
    end.sort_by { |r| [ -r[:score], r[:issue].id ] }

    @tier_filter = %w[severe elevated low].include?(params[:tier]) ? params[:tier] : "all"
    @filtered_risks = @tier_filter == "all" ? @risk_rows : @risk_rows.select { |r| r[:tier] == @tier_filter }
  end

  def mitigate_risk
    return redirect_to web_risks_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    case params[:strategy]
    when "claim"
      issue.update!(assignee: current_user)
      issue.record_activity!(user: current_user, action: "assigned", metadata: { assignee: current_user.name })
      redirect_to web_risks_path, notice: "Claimed ownership of Issue ##{issue.id}."
    when "extend_48h"
      base = [ issue.due_date || Time.current, Time.current ].max
      issue.update!(due_date: base + 2.days)
      issue.record_activity!(user: current_user, action: "updated", metadata: { due_date: issue.due_date.strftime("%Y-%m-%d") })
      redirect_to web_risks_path, notice: "Scheduled due date +48h for Issue ##{issue.id}."
    when "escalate"
      issue.update!(priority: "critical")
      issue.record_activity!(user: current_user, action: "updated", metadata: { priority: "critical" })
      redirect_to web_risks_path, notice: "Escalated Issue ##{issue.id} to critical priority."
    else
      redirect_to web_risks_path, alert: "Unknown mitigation action."
    end
  end

  private

  def filtered_audit_scope
    project_ids = current_team.projects.select(:id)
    scope = Activity.joins(issue: { column: :project })
                    .where(columns: { project_id: project_ids })
                    .includes(:user, issue: { column: :project })
                    .recent
    scope = scope.where(action: params[:action_type]) if Activity::ACTIONS.include?(params[:action_type])
    scope = scope.where(user_id: params[:actor_id]) if params[:actor_id].present?
    scope = scope.where(columns: { project_id: params[:scope_project_id] }) if params[:scope_project_id].present?
    if params[:q].present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)}%"
      scope = scope.where("issues.title ILIKE ?", pattern)
    end
    scope
  end

  def score_issue_risk(issue, blocked_by:, blocking_others:)
    score = 0
    factors = []

    case issue.priority
    when "critical"
      score += 35
      factors << "Critical severity"
    when "high"
      score += 22
      factors << "High severity"
    when "medium"
      score += 10
    end

    if issue.due_date.present? && issue.due_date < Time.current
      score += 35
      factors << "Past due"
    elsif issue.due_date.present? && issue.due_date <= 48.hours.from_now
      score += 20
      factors << "Due within 48h"
    elsif issue.due_date.nil? && issue.priority.in?(%w[critical high])
      score += 10
      factors << "Unscheduled deadline"
    end

    if issue.assignee_id.nil?
      score += 15
      factors << "Unassigned owner"
    end

    if blocked_by.positive?
      score += 20
      factors << "Blocked (#{blocked_by})"
    end

    if blocking_others.positive?
      score += 15
      factors << "Blocks #{blocking_others} downstream"
    end

    clamped = score.clamp(0, 100)
    tier = if clamped >= 60
      "severe"
    elsif clamped >= 35
      "elevated"
    else
      "low"
    end

    { issue: issue, score: clamped, tier: tier, factors: factors }
  end

  def build_sample_email(template_key)
    sample_team = current_team || Team.new(id: 1, name: "Product Engineering", owner: current_user)
    sample_project = current_project || Project.new(id: 1, team_id: sample_team.id || 1, name: "Core Platform", team: sample_team)
    sample_col = current_project&.columns&.order(:position)&.first || Column.new(id: 1, name: "In Progress", project: sample_project)
    sample_issue = current_project&.issues&.includes(column: { project: :team })&.last ||
                   Issue.new(
                     id: 101,
                     title: "Harden webhook signature verification and retry policy",
                     description: "Ensure signed payloads include timestamp headers and exponential retry backoff.",
                     priority: "critical",
                     due_date: 2.days.from_now,
                     column: sample_col
                   )

    case template_key
    when "comment_added"
      sample_comment = if current_project
        Comment.joins(issue: :column).where(columns: { project_id: current_project.id }).includes(:user, issue: { column: :project }).last
      end
      sample_comment ||= Comment.new(
        id: 12,
        body: "Completed the payload verification checks and verified all edge cases. Ready for final sign-off.",
        user: current_user,
        issue: sample_issue,
        created_at: Time.current
      )
      NotificationMailer.comment_added(sample_comment, current_user)
    when "team_invitation"
      sample_inv = current_team&.team_invitations&.last ||
                   TeamInvitation.new(
                     email: current_user.email,
                     role: "developer",
                     token: "bt_invite_preview_9a8b7c6d5e4f3210",
                     expires_at: 7.days.from_now,
                     team: sample_team,
                     invited_by: current_user
                   )
      NotificationMailer.team_invitation(sample_inv)
    when "deadline_reminder"
      NotificationMailer.deadline_reminder(sample_issue, current_user)
    when "weekly_digest"
      stats = compute_digest_preview_stats(sample_project, sample_issue)
      NotificationMailer.weekly_digest(current_user, sample_project, stats)
    else
      NotificationMailer.issue_assigned(sample_issue, current_user)
    end
  end

  def compute_digest_preview_stats(sample_project, fallback_issue)
    if current_project
      cols = current_project.columns.order(:position).to_a
      done_id = cols.size > 1 ? cols.last.id : nil
      all_issues = current_project.issues.to_a
      done_count = done_id ? all_issues.count { |i| i.column_id == done_id } : 0
      total = all_issues.size
      {
        created: all_issues.count { |i| i.created_at >= 7.days.ago },
        completed: done_count,
        overdue: all_issues.count { |i| i.due_date && i.due_date < Time.current && i.column_id != done_id },
        completion_pct: total.positive? ? ((done_count.to_f / total) * 100).round : 0,
        urgent_issues: current_project.issues.where(priority: %w[critical high]).by_severity.limit(5).to_a
      }
    else
      { created: 8, completed: 6, overdue: 1, completion_pct: 75, urgent_issues: [ fallback_issue ] }
    end
  end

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
