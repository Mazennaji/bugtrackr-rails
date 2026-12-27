class SlaEscalationAuditor
  SLA_TARGETS_HOURS = {
    "critical" => 4,
    "high" => 24,
    "medium" => 72,
    "low" => 168
  }.freeze

  PRIORITY_LADDER = %w[low medium high critical].freeze
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, now: Time.current)
    @project = project
    @now = now
  end

  def call
    active_issues = @project.issues
                            .includes(:column, :assignee, :labels)
                            .reject { |issue| done_column?(issue.column) }

    entries = active_issues.map { |issue| evaluate_issue(issue) }
                           .sort_by { |entry| [ status_rank(entry[:sla_status]), -entry[:utilization_pct] ] }

    breached_count = entries.count { |e| e[:sla_status] == :breached }
    at_risk_count = entries.count { |e| e[:sla_status] == :at_risk }
    healthy_count = entries.count { |e| e[:sla_status] == :healthy }
    total = entries.size
    compliance_rate = total.zero? ? 100 : (((total - breached_count).to_f / total) * 100).round(1)

    {
      total_active: total,
      breached_count: breached_count,
      at_risk_count: at_risk_count,
      healthy_count: healthy_count,
      compliance_rate: compliance_rate,
      targets: SLA_TARGETS_HOURS,
      entries: entries
    }
  end

  def escalate!(issue, actor:)
    current_priority = issue.priority.presence || "medium"
    idx = PRIORITY_LADDER.index(current_priority) || 1
    next_priority = PRIORITY_LADDER[[ idx + 1, PRIORITY_LADDER.size - 1 ].min]

    changed = current_priority != next_priority
    issue.update!(priority: next_priority) if changed
    issue.comments.create!(
      user: actor,
      body: changed ? "SLA Escalation: Priority bumped from #{current_priority} to #{next_priority}." : "SLA Escalation: Flagged for immediate attention at #{next_priority} priority."
    )
    issue.record_activity!(
      user: actor,
      action: "updated",
      metadata: { sla_escalated: true, from: current_priority, to: next_priority }
    )
    next_priority
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def evaluate_issue(issue)
    priority = issue.priority.presence || "medium"
    target_hours = SLA_TARGETS_HOURS.fetch(priority, 72)
    age_hours = ((@now - issue.created_at) / 1.hour).round(1)
    utilization_pct = ((age_hours / target_hours) * 100).round(1)
    remaining_hours = (target_hours - age_hours).round(1)

    sla_status = if age_hours > target_hours
                   :breached
    elsif age_hours >= target_hours * 0.75
                   :at_risk
    else
                   :healthy
    end

    {
      issue: issue,
      priority: priority,
      target_hours: target_hours,
      age_hours: age_hours,
      remaining_hours: remaining_hours,
      utilization_pct: utilization_pct,
      sla_status: sla_status
    }
  end

  def status_rank(status)
    case status
    when :breached then 0
    when :at_risk then 1
    else 2
    end
  end
end
