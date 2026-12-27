class ReleaseGateAuditor
  def initialize(project:, sprint: nil)
    @project = project
    @sprint = sprint
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil

    scope = @project.issues.includes(:column, :assignee, :subtasks).to_a
    target_issues = @sprint ? scope.select { |i| i.sprint_id == @sprint.id } : scope
    done_issues, open_issues = target_issues.partition { |i| done_col_id && i.column_id == done_col_id }

    critical_open = open_issues.select { |i| i.priority == "critical" }
    overdue_open = open_issues.select { |i| i.due_date.present? && i.due_date < Time.current }
    unowned_open = open_issues.select { |i| i.assignee_id.nil? }
    blocked_open = find_blocked_open(open_issues, done_col_id)

    subtasks = target_issues.flat_map(&:subtasks)
    subtask_pct = subtasks.any? ? ((subtasks.count(&:completed?).to_f / subtasks.size) * 100).round : 100
    owned_pct = open_issues.any? ? (((open_issues.size - unowned_open.size).to_f / open_issues.size) * 100).round : 100
    stale_open = open_issues.select { |i| i.updated_at < 7.days.ago }

    gates = [
      gate_item(
        title: "Zero Open Critical Blockers",
        status: critical_open.empty? ? "pass" : "fail",
        metric: "#{critical_open.size} critical open",
        detail: critical_open.empty? ? "No critical severity issues remain open." : "Resolve critical issues before shipping."
      ),
      gate_item(
        title: "Dependency Chain Clearance",
        status: blocked_open.empty? ? "pass" : "fail",
        metric: "#{blocked_open.size} blocked",
        detail: blocked_open.empty? ? "All upstream dependencies in target scope are cleared." : "Unblock upstream tasks first."
      ),
      gate_item(
        title: "Schedule & Deadline Integrity",
        status: overdue_open.empty? ? "pass" : (overdue_open.size <= 2 ? "warn" : "fail"),
        metric: "#{overdue_open.size} overdue",
        detail: overdue_open.empty? ? "Zero past-due commitments." : "Reschedule or close overdue deliverables."
      ),
      gate_item(
        title: "Accountable Ownership (>=90%)",
        status: owned_pct >= 90 ? "pass" : (owned_pct >= 70 ? "warn" : "fail"),
        metric: "#{owned_pct}% assigned",
        detail: "#{unowned_open.size} open item(s) without an assignee."
      ),
      gate_item(
        title: "Checklist Verification (>=80%)",
        status: subtask_pct >= 80 ? "pass" : (subtask_pct >= 50 ? "warn" : "fail"),
        metric: "#{subtask_pct}% subtasks done",
        detail: "#{subtasks.count(&:completed?)} of #{subtasks.size} subtasks verified."
      ),
      gate_item(
        title: "Active Execution Freshness",
        status: stale_open.empty? ? "pass" : "warn",
        metric: "#{stale_open.size} stale (7d+)",
        detail: stale_open.empty? ? "All open items have recent activity." : "Review untouched open items."
      )
    ]

    fail_count = gates.count { |g| g[:status] == "fail" }
    warn_count = gates.count { |g| g[:status] == "warn" }
    verdict, verdict_color = if fail_count.positive?
      [ "NO-GO", "#ef4444" ]
    elsif warn_count.positive?
      [ "CAUTION", "#f59e0b" ]
    else
      [ "GO FOR LAUNCH", "#22c55e" ]
    end

    summary = {
      scope_label: @sprint ? @sprint.name : "Full Project",
      total_count: target_issues.size,
      done_count: done_issues.size,
      open_count: open_issues.size,
      verdict: verdict,
      verdict_color: verdict_color,
      pass_count: gates.count { |g| g[:status] == "pass" },
      warn_count: warn_count,
      fail_count: fail_count,
      gates: gates,
      blocking_items: (critical_open + blocked_open).uniq(&:id)
    }

    summary.merge(markdown: render_signoff_markdown(summary))
  end

  private

  def find_blocked_open(open_issues, done_col_id)
    return [] if open_issues.empty?

    deps = IssueDependency.where(issue_id: open_issues.map(&:id)).includes(:blocker).to_a
    blocked_ids = deps.each_with_object(Set.new) do |d, set|
      blocker_open = !(done_col_id && d.blocker.column_id == done_col_id)
      set.add(d.issue_id) if blocker_open
    end
    open_issues.select { |i| blocked_ids.include?(i.id) }
  end

  def gate_item(title:, status:, metric:, detail:)
    color = case status
    when "pass" then "#22c55e"
    when "warn" then "#f59e0b"
    else "#ef4444"
    end
    { title: title, status: status, metric: metric, detail: detail, color: color }
  end

  def render_signoff_markdown(data)
    lines = [
      "# Release Readiness Sign-Off: #{@project.name} (#{data[:scope_label]})",
      "",
      "- **Verdict:** #{data[:verdict]}",
      "- **Generated:** #{Time.current.strftime('%Y-%m-%d %H:%M UTC')}",
      "- **Scope:** #{data[:done_count]} shipped / #{data[:total_count]} total (#{data[:open_count]} open)",
      "- **Gate Summary:** #{data[:pass_count]} Passed, #{data[:warn_count]} Warnings, #{data[:fail_count]} Failed",
      "",
      "## Release Gate Checklist"
    ]

    data[:gates].each do |g|
      mark = g[:status] == "pass" ? "[x]" : "[ ]"
      lines << "- #{mark} **#{g[:title]}** (#{g[:status].upcase}: #{g[:metric]}) - #{g[:detail]}"
    end

    if data[:blocking_items].any?
      lines << ""
      lines << "## Blocking Issues Requiring Resolution"
      data[:blocking_items].each do |i|
        lines << "- **##{i.id}** [#{i.priority.to_s.upcase}] #{i.title} (Stage: #{i.column.name})"
      end
    end

    lines.join("\n")
  end
end
