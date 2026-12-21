class WorkflowHygieneEngine
  STALE_DAYS = 5

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    columns = @project.columns.order(:position).to_a
    first_col = columns.first
    done_col = columns.size > 1 ? columns.last : nil
    issues = @project.issues.includes(:column, :assignee, :subtasks, :sprint).to_a
    active_sprint_ids = @project.sprints.where(status: "active").pluck(:id).to_set

    rules = [
      build_critical_unassigned_rule(issues, done_col),
      build_done_with_open_subtasks_rule(issues, done_col),
      build_overdue_in_backlog_rule(issues, first_col, done_col),
      build_active_sprint_unowned_rule(issues, active_sprint_ids, done_col),
      build_stalled_in_progress_rule(issues, first_col, done_col)
    ]

    total_violations = rules.sum { |r| r[:issues].size }
    denom = [ issues.size * 2, 10 ].max
    penalty = ((total_violations.to_f / denom) * 100).round
    compliance_score = (100 - penalty).clamp(0, 100)

    {
      total_issues: issues.size,
      total_violations: total_violations,
      compliance_score: compliance_score,
      grade: score_to_grade(compliance_score),
      rules: rules
    }
  end

  def auto_fix!(rule_key, actor:)
    report = call
    target_rule = report[:rules].find { |r| r[:key] == rule_key.to_s }
    return 0 unless target_rule && target_rule[:issues].any?

    columns = @project.columns.order(:position).to_a
    second_col = columns[1] || columns.first
    fixed = 0

    case rule_key.to_s
    when "critical_unassigned", "active_sprint_unowned"
      target_rule[:issues].each do |issue|
        owner = pick_lightest_member || actor
        issue.update!(assignee: owner)
        issue.record_activity!(user: actor, action: "assigned", metadata: { assignee: owner.name, hygiene_fix: rule_key })
        fixed += 1
      end
    when "done_with_open_subtasks"
      target_rule[:issues].each do |issue|
        issue.subtasks.where(completed: false).update_all(completed: true, updated_at: Time.current)
        issue.record_activity!(user: actor, action: "updated", metadata: { subtasks: "completed", hygiene_fix: rule_key })
        fixed += 1
      end
    when "overdue_in_backlog"
      target_rule[:issues].each do |issue|
        updates = { due_date: 3.days.from_now }
        updates[:column_id] = second_col.id if second_col && second_col.id != columns.last&.id
        issue.update!(updates)
        issue.record_activity!(user: actor, action: "moved", metadata: { column: issue.column.name, hygiene_fix: rule_key })
        fixed += 1
      end
    when "stalled_in_progress"
      target_rule[:issues].each do |issue|
        issue.touch
        issue.record_activity!(user: actor, action: "updated", metadata: { nudged: true, hygiene_fix: rule_key })
        fixed += 1
      end
    end

    fixed
  end

  private

  def build_critical_unassigned_rule(issues, done_col)
    violators = issues.select do |i|
      !(done_col && i.column_id == done_col.id) && i.priority.in?(%w[critical high]) && i.assignee_id.nil?
    end
    {
      key: "critical_unassigned",
      title: "High/Critical Open Work Without Owner",
      fix_label: "Auto-Assign Lightest Member",
      severity: "high",
      description: "Urgent issues should always have a clear accountable assignee.",
      issues: violators
    }
  end

  def build_done_with_open_subtasks_rule(issues, done_col)
    violators = if done_col
      issues.select { |i| i.column_id == done_col.id && i.subtasks.any? { |st| !st.completed? } }
    else
      []
    end
    {
      key: "done_with_open_subtasks",
      title: "Completed Issues With Unchecked Subtasks",
      fix_label: "Mark Remaining Subtasks Complete",
      severity: "medium",
      description: "Issues in the final column still carry open checklist items.",
      issues: violators
    }
  end

  def build_overdue_in_backlog_rule(issues, first_col, done_col)
    violators = if first_col
      issues.select do |i|
        i.column_id == first_col.id && !(done_col && first_col.id == done_col.id) && i.due_date.present? && i.due_date < Time.current
      end
    else
      []
    end
    {
      key: "overdue_in_backlog",
      title: "Past-Due Issues Still in Initial Stage",
      fix_label: "Advance Stage & Reschedule +3d",
      severity: "high",
      description: "Overdue items have not yet moved out of the entry column.",
      issues: violators
    }
  end

  def build_active_sprint_unowned_rule(issues, active_sprint_ids, done_col)
    violators = issues.select do |i|
      i.sprint_id && active_sprint_ids.include?(i.sprint_id) && !(done_col && i.column_id == done_col.id) && i.assignee_id.nil?
    end
    {
      key: "active_sprint_unowned",
      title: "Active Sprint Scope Without Assignee",
      fix_label: "Auto-Assign Team Owner",
      severity: "medium",
      description: "Committed active sprint items need a designated owner.",
      issues: violators
    }
  end

  def build_stalled_in_progress_rule(issues, first_col, done_col)
    cutoff = STALE_DAYS.days.ago
    violators = issues.select do |i|
      in_middle = !(first_col && i.column_id == first_col.id) && !(done_col && i.column_id == done_col.id)
      in_middle && i.updated_at < cutoff
    end
    {
      key: "stalled_in_progress",
      title: "In-Progress Work Untouched for #{STALE_DAYS}+ Days",
      fix_label: "Nudge & Refresh Activity Timestamp",
      severity: "low",
      description: "Mid-flight work with no recent activity may be silently blocked.",
      issues: violators
    }
  end

  def pick_lightest_member
    return nil unless @team

    members = @team.users.order(:name).to_a
    return nil if members.empty?

    columns = @project.columns.order(:position).to_a
    done_id = columns.size > 1 ? columns.last.id : nil
    scope = @project.issues.reorder(nil)
    scope = scope.where.not(column_id: done_id) if done_id
    counts = scope.group(:assignee_id).count
    members.min_by { |u| [ counts[u.id].to_i, u.id ] }
  end

  def score_to_grade(score)
    if score >= 90 then "A"
    elsif score >= 78 then "B"
    elsif score >= 62 then "C"
    else "D"
    end
  end
end
