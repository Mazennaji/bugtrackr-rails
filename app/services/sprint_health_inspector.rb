class SprintHealthInspector
  def initialize(project:, sprint:)
    @project = project
    @sprint = sprint
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    issues = @sprint.issues.includes(:column, :assignee, :subtasks).to_a
    done_issues, open_issues = issues.partition { |i| done_col_id && i.column_id == done_col_id }

    start_anchor = @sprint.starts_at || @sprint.created_at
    creep_issues = issues.select { |i| start_anchor && i.created_at > (start_anchor + 2.hours) }
    creep_pct = issues.any? ? ((creep_issues.size.to_f / issues.size) * 100).round : 0

    unowned_open = open_issues.select { |i| i.assignee_id.nil? }
    urgent_open = open_issues.select { |i| i.priority.in?(%w[critical high]) }
    blocked_open = detect_blocked_open(open_issues, done_col_id)
    with_subtasks = open_issues.count { |i| i.subtasks.any? }
    subtask_coverage_pct = open_issues.any? ? ((with_subtasks.to_f / open_issues.size) * 100).round : 100

    days_remaining = @sprint.ends_at ? [ (@sprint.ends_at.to_date - Date.current).to_i, 0 ].max : 7
    signals = build_signals(creep_issues.size, creep_pct, unowned_open.size, blocked_open.size, urgent_open.size, days_remaining, subtask_coverage_pct)

    penalty = (creep_pct * 0.4) + (unowned_open.size * 7) + (blocked_open.size * 12)
    penalty += (urgent_open.size * 5) if days_remaining <= 2
    score = (100 - penalty.round).clamp(0, 100)

    {
      sprint: @sprint,
      total_count: issues.size,
      open_count: open_issues.size,
      done_count: done_issues.size,
      days_remaining: days_remaining,
      readiness_score: score,
      grade: grade_for(score),
      scope_creep_pct: creep_pct,
      scope_creep_issues: creep_issues,
      blocked_issues: blocked_open,
      unowned_issues: unowned_open,
      signals: signals
    }
  end

  private

  def detect_blocked_open(open_issues, done_col_id)
    return [] if open_issues.empty?

    open_ids = open_issues.map(&:id)
    deps = IssueDependency.where(issue_id: open_ids).includes(:blocker).to_a
    blocked_id_set = deps.each_with_object(Set.new) do |d, set|
      blocker_open = !(done_col_id && d.blocker.column_id == done_col_id)
      set.add(d.issue_id) if blocker_open
    end
    open_issues.select { |i| blocked_id_set.include?(i.id) }
  end

  def build_signals(creep_n, creep_pct, unowned_n, blocked_n, urgent_n, days_rem, checklist_pct)
    [
      {
        title: "Mid-Sprint Scope Creep",
        value: "#{creep_n} issues (#{creep_pct}%)",
        status: creep_pct > 25 ? "risk" : (creep_pct.positive? ? "warning" : "healthy"),
        advice: creep_n.zero? ? "Scope remained stable after sprint kickoff." : "Review late additions before committing further work."
      },
      {
        title: "Accountable Ownership",
        value: unowned_n.zero? ? "100% assigned" : "#{unowned_n} unowned",
        status: unowned_n > 2 ? "risk" : (unowned_n.positive? ? "warning" : "healthy"),
        advice: unowned_n.zero? ? "Every open sprint item has a clear owner." : "Assign owners to unowned sprint commitments."
      },
      {
        title: "Blocker Exposure",
        value: "#{blocked_n} blocked",
        status: blocked_n.positive? ? "risk" : "healthy",
        advice: blocked_n.zero? ? "Zero unresolved upstream dependencies." : "Unblock upstream tasks to avoid sprint carryover."
      },
      {
        title: "Carryover Pressure",
        value: "#{urgent_n} high/critical · #{days_rem}d left",
        status: (urgent_n >= 3 && days_rem <= 2) ? "risk" : "healthy",
        advice: days_rem <= 2 && urgent_n.positive? ? "Prioritize high/critical items before sprint close." : "Remaining window aligns with urgent load."
      },
      {
        title: "Checklist Breakdown",
        value: "#{checklist_pct}% with subtasks",
        status: checklist_pct < 30 ? "warning" : "healthy",
        advice: "Decomposed tasks finish with fewer surprises."
      }
    ]
  end

  def grade_for(score)
    if score >= 88 then "A"
    elsif score >= 74 then "B"
    elsif score >= 58 then "C"
    else "D"
    end
  end
end
