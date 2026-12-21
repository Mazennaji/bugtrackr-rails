class SprintAutoComposer
  BASE_HOURS = {
    "critical" => 6.0,
    "high" => 4.5,
    "medium" => 3.0,
    "low" => 1.5
  }.freeze

  PRIORITY_IMPACT = {
    "critical" => 45,
    "high" => 30,
    "medium" => 18,
    "low" => 8
  }.freeze

  def initialize(project:, team:, budget_hours: 40)
    @project = project
    @team = team
    @budget_hours = budget_hours.to_f.clamp(4.0, 400.0)
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    backlog = @project.issues
                      .where(sprint_id: nil)
                      .includes(:column, :assignee, :labels, :subtasks)
                      .reject { |i| done_col_id && i.column_id == done_col_id }

    blocked_ids, downstream_counts = dependency_signals(done_col_id)
    members = @team ? @team.users.order(:name).to_a : []
    member_hours = members.each_with_object({}) { |u, h| h[u.id] = 0.0 }

    scored = backlog.map do |issue|
      est = estimate_hours(issue)
      blocked = blocked_ids.include?(issue.id)
      impact, reasons = compute_impact(issue, blocked, downstream_counts[issue.id])
      density = (impact.to_f / est).round(2)
      {
        issue: issue,
        hours: est,
        blocked: blocked,
        impact: impact,
        density: density,
        reasons: reasons
      }
    end.sort_by { |row| [ row[:blocked] ? 1 : 0, -row[:density], -row[:impact], row[:issue].id ] }

    selected = []
    deferred = []
    used_hours = 0.0

    scored.each do |row|
      if !row[:blocked] && (used_hours + row[:hours]) <= @budget_hours
        owner = row[:issue].assignee || pick_balanced_member(members, member_hours)
        member_hours[owner.id] = member_hours[owner.id].to_f + row[:hours] if owner
        selected << row.merge(suggested_owner: owner)
        used_hours = (used_hours + row[:hours]).round(1)
      else
        deferred << row
      end
    end

    utilization = @budget_hours.positive? ? ((used_hours / @budget_hours) * 100).round.clamp(0, 100) : 0

    {
      budget_hours: @budget_hours.round(1),
      used_hours: used_hours,
      utilization_pct: utilization,
      selected: selected,
      deferred: deferred,
      total_impact: selected.sum { |r| r[:impact] }
    }
  end

  def commit!(sprint:, actor:, assign_owners: true)
    plan = call
    return 0 if plan[:selected].empty?

    ActiveRecord::Base.transaction do
      plan[:selected].each do |row|
        issue = row[:issue]
        updates = { sprint_id: sprint.id }
        if assign_owners && issue.assignee_id.nil? && row[:suggested_owner]
          updates[:assignee_id] = row[:suggested_owner].id
        end
        issue.update!(updates)
        issue.record_activity!(
          user: actor,
          action: "updated",
          metadata: { sprint: sprint.name, auto_composed: true }
        )
      end
    end

    plan[:selected].size
  end

  private

  def estimate_hours(issue)
    base = BASE_HOURS.fetch(issue.priority.to_s, 3.0)
    open_subtasks = issue.subtasks.count { |st| !st.completed? }
    (base + ([ open_subtasks, 6 ].min * 0.5)).round(1)
  end

  def compute_impact(issue, blocked, downstream_n)
    score = PRIORITY_IMPACT.fetch(issue.priority.to_s, 15)
    reasons = [ "#{issue.priority.to_s.capitalize} severity" ]

    if issue.due_date.present?
      if issue.due_date < Time.current
        score += 28
        reasons << "Past due"
      elsif issue.due_date <= 7.days.from_now
        score += 16
        reasons << "Due within 7d"
      end
    end

    if downstream_n.positive?
      score += downstream_n * 14
      reasons << "Unlocks #{downstream_n} downstream"
    end

    if blocked
      score = [ score - 50, 1 ].max
      reasons << "Deferred (blocked upstream)"
    end

    [ score, reasons ]
  end

  def dependency_signals(done_col_id)
    deps = IssueDependency.joins(issue: :column)
                          .where(columns: { project_id: @project.id })
                          .includes(:blocker)
    blocked_ids = Set.new
    downstream = Hash.new(0)
    deps.each do |d|
      blocker_open = !(done_col_id && d.blocker.column_id == done_col_id)
      if blocker_open
        blocked_ids.add(d.issue_id)
        downstream[d.blocker_id] += 1
      end
    end
    [ blocked_ids, downstream ]
  end

  def pick_balanced_member(members, member_hours)
    return nil if members.empty?

    members.min_by { |u| [ member_hours[u.id].to_f, u.id ] }
  end
end
