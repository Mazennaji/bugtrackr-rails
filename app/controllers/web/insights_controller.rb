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
    @in_progress_issues = current_project.issues.where(column_id: in_progress_cols.map(&:id)).includes(:column, :assignee).by_severity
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
    in_progress = current_project.issues.where(column_id: in_progress_cols.map(&:id)).includes(:column, :assignee).by_severity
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

  def leaderboard
    return unless current_team && current_project

    done_col = current_project.columns.order(:position).last
    issues = current_project.issues
    @rankings = current_team.team_members.includes(user: { avatar_attachment: :blob }).map do |tm|
      uid = tm.user_id
      completed = done_col ? issues.where(assignee_id: uid, column_id: done_col.id).count : 0
      comments = Comment.joins(issue: :column).where(columns: { project_id: current_project.id }, user_id: uid).count
      minutes = Worklog.joins(issue: :column).where(columns: { project_id: current_project.id }, user_id: uid).sum(:minutes)
      activities = Activity.joins(issue: :column).where(columns: { project_id: current_project.id }, user_id: uid).count
      score = (completed * 10) + (comments * 2) + (minutes / 15) + activities
      { user: tm.user, role: tm.role, completed: completed, comments: comments, minutes: minutes, activities: activities, score: score }
    end.sort_by { |r| -r[:score] }
  end

  def health
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    all_issues = current_project.issues
    open_issues = done_col_id ? all_issues.where.not(column_id: done_col_id) : all_issues

    @total = all_issues.count
    @open_count = open_issues.count
    @overdue = open_issues.where("due_date < ?", Time.current).count
    @unassigned = open_issues.where(assignee_id: nil).count
    @critical_open = open_issues.where(priority: "critical").count
    @blocked = IssueDependency.joins(issue: :column).where(columns: { project_id: current_project.id }).distinct.count(:issue_id)

    penalty = (@overdue * 8) + (@critical_open * 10) + (@blocked * 6) + (@unassigned * 2)
    @score = [ 100 - penalty, 15 ].max
    @grade = if @score >= 85
      { label: "Healthy", color: "#10b981" }
    elsif @score >= 60
      { label: "Needs Attention", color: "#f59e0b" }
    else
      { label: "At Risk", color: "var(--primary)" }
    end
  end

  def roadmap
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :asc).map do |sp|
      prog = sp.progress
      total = prog[:total_issues]
      done = prog[:completed_issues]
      pct = total.positive? ? ((done.to_f / total) * 100).round : 0
      { sprint: sp, total: total, done: done, pct: pct }
    end
  end

  def stale
    return unless current_project

    @days = [ 3, 7, 14, 30 ].include?(params[:days].to_i) ? params[:days].to_i : 7
    columns = current_project.columns.order(:position).to_a
    @done_col = columns.size > 1 ? columns.last : nil
    scope = current_project.issues.where("issues.updated_at < ?", @days.days.ago).includes(:column, :assignee).order(updated_at: :asc)
    scope = scope.where.not(column_id: @done_col.id) if @done_col
    @stale_issues = scope
  end

  def bump_issue
    return redirect_to web_stale_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    issue.touch
    issue.record_activity!(user: current_user, action: "updated", metadata: { bumped: true })
    redirect_to web_stale_path(days: params[:days]), notice: "Bumped Issue ##{issue.id} as active."
  end

  def files
    return unless current_project

    issues_with_files = current_project.issues.includes(:column, attachments_attachments: :blob).order(created_at: :desc)
    @file_entries = issues_with_files.flat_map do |issue|
      issue.attachments.map { |att| { issue: issue, attachment: att } }
    end
  end

  def label_insights
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    @label_stats = current_project.labels.includes(:issues).order(:name).map do |lbl|
      total = lbl.issues.size
      done = done_col_id ? lbl.issues.count { |i| i.column_id == done_col_id } : 0
      overdue = lbl.issues.count { |i| i.due_date.present? && i.due_date < Time.current && i.column_id != done_col_id }
      pct = total.positive? ? ((done.to_f / total) * 100).round : 0
      { label: lbl, total: total, done: done, open: total - done, overdue: overdue, pct: pct }
    end.sort_by { |s| -s[:total] }
  end

  def digest
    return unless current_project

    since = 7.days.ago
    @created_issues = current_project.issues.where(created_at: since..Time.current).includes(:column).order(created_at: :desc)
    done_col = current_project.columns.order(:position).last
    @completed_issues = done_col ? done_col.issues.where(updated_at: since..Time.current).order(updated_at: :desc) : Issue.none
    @comments_count = Comment.joins(issue: :column).where(columns: { project_id: current_project.id }, created_at: since..Time.current).count
    @weekly_minutes = Worklog.joins(issue: :column).where(columns: { project_id: current_project.id }, logged_at: since..Time.current).sum(:minutes)
    @markdown = build_digest_markdown(@created_issues, @completed_issues, @comments_count, @weekly_minutes)
  end

  def download_digest
    return redirect_to web_digest_path, alert: "Select a project first." unless current_project

    since = 7.days.ago
    created = current_project.issues.where(created_at: since..Time.current).order(created_at: :desc)
    done_col = current_project.columns.order(:position).last
    completed = done_col ? done_col.issues.where(updated_at: since..Time.current).order(updated_at: :desc) : Issue.none
    comments = Comment.joins(issue: :column).where(columns: { project_id: current_project.id }, created_at: since..Time.current).count
    minutes = Worklog.joins(issue: :column).where(columns: { project_id: current_project.id }, logged_at: since..Time.current).sum(:minutes)

    send_data build_digest_markdown(created, completed, comments, minutes),
              filename: "#{current_project.name.parameterize}-weekly-digest-#{Date.current}.md",
              type: "text/markdown; charset=utf-8"
  end

  def import
    return unless current_project

    @columns = current_project.columns.order(:position)
    @sprints = current_project.sprints.order(created_at: :desc)
  end

  def run_import
    return redirect_to web_import_path, alert: "Select a project first." unless current_project

    column = current_project.columns.find(params[:column_id])
    sprint = params[:sprint_id].present? ? current_project.sprints.find_by(id: params[:sprint_id]) : nil
    default_priority = Issue::PRIORITIES.include?(params[:default_priority]) ? params[:default_priority] : "medium"
    raw_lines = params[:lines].to_s.lines.map(&:strip).reject(&:blank?).first(50)
    return redirect_to web_import_path, alert: "Paste at least one issue title." if raw_lines.empty?

    created_count = 0
    ActiveRecord::Base.transaction do
      raw_lines.each do |line|
        title_part, prio_part = line.split("|", 2).map(&:strip)
        next if title_part.blank?

        prio = prio_part && Issue::PRIORITIES.include?(prio_part.downcase) ? prio_part.downcase : default_priority
        issue = column.issues.create!(title: title_part, priority: prio, sprint: sprint)
        issue.record_activity!(user: current_user, action: "created", metadata: { column: column.name, bulk_import: true })
        created_count += 1
      end
    end

    redirect_to web_board_path, notice: "Imported #{created_count} issue(s) into #{column.name}!"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_import_path, alert: e.message
  end

  def import_json
    return redirect_to web_import_path, alert: "Select a project first." unless current_project
    return redirect_to web_import_path, alert: "Choose a JSON backup file." if params[:file].blank?

    data = JSON.parse(params[:file].read)
    imported_issues = 0

    ActiveRecord::Base.transaction do
      label_map = current_project.labels.index_by { |l| l.name.downcase }
      Array(data["labels"]).each do |raw_lbl|
        name = raw_lbl["name"].to_s.strip
        next if name.blank? || label_map.key?(name.downcase)

        color = raw_lbl["color"].to_s.match?(/\A#[0-9a-fA-F]{6}\z/) ? raw_lbl["color"] : "#3b82f6"
        label_map[name.downcase] = current_project.labels.create!(name: name, color: color)
      end

      Array(data["sprints"]).each do |raw_sp|
        sp_name = raw_sp["name"].to_s.strip
        next if sp_name.blank? || current_project.sprints.exists?(name: sp_name)

        status = %w[planned active completed].include?(raw_sp["status"]) ? raw_sp["status"] : "planned"
        current_project.sprints.create!(name: sp_name, goal: raw_sp["goal"], status: status)
      end

      Array(data["columns"]).first(15).each do |raw_col|
        col_name = raw_col["name"].to_s.strip
        next if col_name.blank?

        col = current_project.columns.find_by("LOWER(name) = ?", col_name.downcase) ||
              current_project.columns.create!(name: col_name, position: current_project.columns.count + 1)

        Array(raw_col["issues"]).first(100).each do |raw_issue|
          title = raw_issue["title"].to_s.strip
          next if title.blank?

          prio = Issue::PRIORITIES.include?(raw_issue["priority"]) ? raw_issue["priority"] : "medium"
          due = raw_issue["due_date"].present? ? (Time.zone.parse(raw_issue["due_date"].to_s) rescue nil) : nil
          issue = col.issues.create!(title: title, description: raw_issue["description"], priority: prio, due_date: due)
          Array(raw_issue["labels"]).each do |lname|
            lbl = label_map[lname.to_s.downcase]
            issue.issue_labels.find_or_create_by!(label: lbl) if lbl
          end
          Array(raw_issue["subtasks"]).each_with_index do |raw_st, idx|
            st_title = raw_st["title"].to_s.strip
            next if st_title.blank?

            issue.subtasks.create!(title: st_title, completed: ActiveModel::Type::Boolean.new.cast(raw_st["completed"]), position: idx + 1)
          end
          issue.record_activity!(user: current_user, action: "created", metadata: { column: col.name, json_restore: true })
          imported_issues += 1
        end
      end
    end

    redirect_to web_board_path, notice: "Restored #{imported_issues} issue(s) from JSON backup!"
  rescue JSON::ParserError
    redirect_to web_import_path, alert: "Invalid JSON file format."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_import_path, alert: e.message
  end

  def portfolio
    return unless current_team

    @project_cards = current_team.projects.includes(:columns, :sprints, :issues).order(:name).map do |proj|
      cols = proj.columns.sort_by(&:position)
      done_col_id = cols.size > 1 ? cols.last.id : nil
      issues = proj.issues.to_a
      total = issues.size
      done = done_col_id ? issues.count { |i| i.column_id == done_col_id } : 0
      overdue = issues.count { |i| i.due_date.present? && i.due_date < Time.current && i.column_id != done_col_id }
      critical = issues.count { |i| i.priority == "critical" && i.column_id != done_col_id }
      active_sprint = proj.sprints.find { |s| s.status == "active" }
      pct = total.positive? ? ((done.to_f / total) * 100).round : 0
      { project: proj, total: total, done: done, open: total - done, overdue: overdue, critical: critical, pct: pct, active_sprint: active_sprint }
    end
  end

  def throughput
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    issues = current_project.issues.to_a
    done_issues = done_col_id ? issues.select { |i| i.column_id == done_col_id } : []

    @weeks = (0..7).to_a.reverse.map do |weeks_ago|
      start_at = weeks_ago.weeks.ago.beginning_of_week
      end_at = weeks_ago.weeks.ago.end_of_week
      created_cnt = issues.count { |i| i.created_at >= start_at && i.created_at <= end_at }
      completed_cnt = done_issues.count { |i| i.updated_at >= start_at && i.updated_at <= end_at }
      { label: start_at.strftime("%b %d"), created: created_cnt, completed: completed_cnt, delta: created_cnt - completed_cnt }
    end
    @max_bar = [ @weeks.flat_map { |w| [ w[:created], w[:completed] ] }.max.to_i, 1 ].max

    cycle_hours = done_issues.map { |i| [ (i.updated_at - i.created_at) / 3600.0, 0.1 ].max }
    @avg_cycle_hours = cycle_hours.any? ? (cycle_hours.sum / cycle_hours.size).round(1) : 0
    @total_created_8w = @weeks.sum { |w| w[:created] }
    @total_completed_8w = @weeks.sum { |w| w[:completed] }
  end

  def duplicates
    return unless current_project

    columns = current_project.columns.order(:position).to_a
    @done_col = columns.size > 1 ? columns.last : nil
    open_scope = current_project.issues.includes(:column, :assignee).reorder(created_at: :desc)
    open_scope = open_scope.where.not(column_id: @done_col.id) if @done_col
    open_issues = open_scope.limit(120).to_a

    @duplicate_pairs = find_similar_issue_pairs(open_issues)
  end

  def close_duplicate
    return redirect_to web_duplicates_path, alert: "Select a project first." unless current_project

    done_col = current_project.columns.order(:position).last
    return redirect_to web_duplicates_path, alert: "Create at least two columns first." unless done_col

    dup_issue = current_project.issues.find(params[:id])
    original = current_project.issues.find_by(id: params[:original_id])
    from_name = dup_issue.column.name
    dup_issue.update!(column: done_col)
    dup_issue.record_activity!(
      user: current_user,
      action: "moved",
      metadata: { from: from_name, to: done_col.name, duplicate_of: original&.id }
    )
    redirect_to web_duplicates_path, notice: "Closed Issue ##{dup_issue.id} as duplicate into #{done_col.name}."
  end

  def my_timesheet
    @logs = Worklog.where(user_id: current_user.id)
                   .includes(issue: { column: :project })
                   .recent
                   .limit(60)
    @week_days = (0..6).to_a.reverse.map do |days_ago|
      day = days_ago.days.ago.to_date
      mins = Worklog.where(user_id: current_user.id, logged_at: day.beginning_of_day..day.end_of_day).sum(:minutes)
      { date: day, minutes: mins }
    end
    @week_total_minutes = @week_days.sum { |d| d[:minutes] }
    @max_day_minutes = [ @week_days.map { |d| d[:minutes] }.max.to_i, 60 ].max

    accessible_project_ids = Project.where(team_id: current_user.team_ids).select(:id)
    @loggable_issues = Issue.joins(:column)
                            .where(columns: { project_id: accessible_project_ids })
                            .includes(column: :project)
                            .reorder(updated_at: :desc)
                            .limit(40)
  end

  def log_personal_time
    accessible_project_ids = Project.where(team_id: current_user.team_ids).select(:id)
    issue = Issue.joins(:column).where(columns: { project_id: accessible_project_ids }).find(params[:issue_id])
    issue.worklogs.create!(user: current_user, minutes: params[:minutes], note: params[:note])
    redirect_to web_my_timesheet_path, notice: "Logged #{params[:minutes]}m on Issue ##{issue.id}."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_my_timesheet_path, alert: e.message
  end

  def export_my_timesheet_csv
    logs = Worklog.where(user_id: current_user.id).includes(issue: { column: :project }).recent
    rows = logs.map do |w|
      [ w.logged_at&.iso8601, w.issue.column.project.name, "##{w.issue_id}", w.issue.title, w.minutes, (w.minutes / 60.0).round(2), w.note ]
    end
    csv_data = CsvBuilder.generate(
      headers: [ "Logged At", "Project", "Issue ID", "Issue Title", "Minutes", "Hours", "Note" ],
      rows: rows
    )
    send_data csv_data,
              filename: "my-timesheet-#{Date.current}.csv",
              type: "text/csv; charset=utf-8"
  end

  private

  STOP_WORDS = %w[the a an and or to in on of for with is are fix bug add update issue].freeze

  def find_similar_issue_pairs(issues)
    tokenized = issues.map do |issue|
      words = issue.title.to_s.downcase.scan(/[a-z0-9]{2,}/) - STOP_WORDS
      [ issue, words.uniq ]
    end

    pairs = []
    tokenized.each_with_index do |(issue_a, words_a), idx|
      next if words_a.empty?

      tokenized[(idx + 1)..].each do |issue_b, words_b|
        next if words_b.empty?

        shared = (words_a & words_b).size
        next if shared.zero?

        union = (words_a | words_b).size
        score = ((shared.to_f / union) * 100).round
        norm_a = issue_a.title.to_s.downcase.strip
        norm_b = issue_b.title.to_s.downcase.strip
        score = [ score, 85 ].max if norm_a == norm_b || (norm_a.length > 8 && norm_b.include?(norm_a)) || (norm_b.length > 8 && norm_a.include?(norm_b))
        pairs << { primary: issue_b, duplicate: issue_a, score: score, shared_terms: (words_a & words_b) } if score >= 40
      end
    end
    pairs.sort_by { |p| -p[:score] }.first(25)
  end

  def build_digest_markdown(created, completed, comments_count, minutes)
    lines = [
      "# Weekly Digest: #{current_project.name} (#{7.days.ago.to_date} to #{Date.current})",
      "",
      "- New Issues Created: #{created.size}",
      "- Issues Completed: #{completed.size}",
      "- Comments Posted: #{comments_count}",
      "- Time Logged: #{(minutes / 60.0).round(1)}h",
      "",
      "## Completed This Week"
    ]
    if completed.empty?
      lines << "- No issues completed in the last 7 days."
    else
      completed.each { |i| lines << "- **##{i.id}** #{i.title} (#{i.priority})" }
    end
    lines << ""
    lines << "## Newly Created"
    if created.empty?
      lines << "- No new issues created in the last 7 days."
    else
      created.each { |i| lines << "- **##{i.id}** #{i.title} (#{i.priority})" }
    end
    lines.join("\n")
  end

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
