class WorkloadRebalancer
  WEIGHTS = {
    "critical" => 4,
    "high" => 3,
    "medium" => 2,
    "low" => 1
  }.freeze

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    members = @team ? @team.users.order(:name).to_a : []
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    col_rank = columns.each_with_index.to_h { |c, idx| [ c.id, idx ] }

    open_issues = @project.issues.includes(:column, :assignee).reject { |i| done_col_id && i.column_id == done_col_id }
    return empty_result if members.empty?

    buckets = members.each_with_object({}) { |u, h| h[u.id] = [] }
    unassigned = []
    open_issues.each do |issue|
      if issue.assignee_id && buckets.key?(issue.assignee_id)
        buckets[issue.assignee_id] << issue
      else
        unassigned << issue
      end
    end

    before_counts = buckets.transform_values(&:size)
    before_points = buckets.transform_values { |list| list.sum { |i| issue_weight(i) } }

    sim_buckets = buckets.transform_values(&:dup)
    transfers = compute_transfers(members, sim_buckets, col_rank)
    unassigned_assignments = assign_unassigned(members, unassigned, sim_buckets)

    after_counts = sim_buckets.transform_values(&:size)
    after_points = sim_buckets.transform_values { |list| list.sum { |i| issue_weight(i) } }

    snapshots = members.map do |u|
      {
        user: u,
        before_count: before_counts[u.id],
        before_points: before_points[u.id],
        after_count: after_counts[u.id],
        after_points: after_points[u.id],
        delta_count: after_counts[u.id] - before_counts[u.id]
      }
    end.sort_by { |s| -s[:before_points] }

    max_points = [ snapshots.flat_map { |s| [ s[:before_points], s[:after_points] ] }.max.to_i, 1 ].max

    {
      snapshots: snapshots,
      max_points: max_points,
      transfers: transfers,
      unassigned_assignments: unassigned_assignments,
      spread_before: spread(before_points.values),
      spread_after: spread(after_points.values)
    }
  end

  def apply_plan!(actor:)
    plan = call
    applied = 0
    (plan[:transfers] + plan[:unassigned_assignments]).each do |move|
      move[:issue].update!(assignee_id: move[:to_user].id)
      move[:issue].record_activity!(
        user: actor,
        action: "assigned",
        metadata: { assignee: move[:to_user].name, rebalanced: true }
      )
      applied += 1
    end
    applied
  end

  private

  def compute_transfers(members, sim_buckets, col_rank)
    return [] if members.size < 2

    moves = []
    max_iterations = 25

    max_iterations.times do
      ranked = members.sort_by { |u| [ sim_buckets[u.id].sum { |i| issue_weight(i) }, sim_buckets[u.id].size ] }
      lightest = ranked.first
      busiest = ranked.last

      busiest_pts = sim_buckets[busiest.id].sum { |i| issue_weight(i) }
      lightest_pts = sim_buckets[lightest.id].sum { |i| issue_weight(i) }
      break if (busiest_pts - lightest_pts) < 3 || sim_buckets[busiest.id].size <= 1

      candidate = sim_buckets[busiest.id]
                  .sort_by { |i| [ col_rank[i.column_id].to_i, issue_weight(i) ] }
                  .first
      break unless candidate

      w = issue_weight(candidate)
      break if (lightest_pts + w) >= busiest_pts

      sim_buckets[busiest.id].delete(candidate)
      sim_buckets[lightest.id] << candidate
      moves << {
        issue: candidate,
        from_user: busiest,
        to_user: lightest,
        weight: w,
        reason: "Shifts #{w} effort pts from #{busiest.name} (#{busiest_pts} pts) to #{lightest.name} (#{lightest_pts} pts)"
      }
    end

    moves
  end

  def assign_unassigned(members, unassigned, sim_buckets)
    unassigned.sort_by { |i| -issue_weight(i) }.map do |issue|
      lightest = members.min_by { |u| [ sim_buckets[u.id].sum { |i| issue_weight(i) }, sim_buckets[u.id].size ] }
      sim_buckets[lightest.id] << issue
      {
        issue: issue,
        from_user: nil,
        to_user: lightest,
        weight: issue_weight(issue),
        reason: "Assigns unowned task to #{lightest.name} with lowest projected queue"
      }
    end
  end

  def issue_weight(issue)
    WEIGHTS.fetch(issue.priority.to_s, 2)
  end

  def spread(values)
    return 0 if values.empty?

    values.max.to_i - values.min.to_i
  end

  def empty_result
    { snapshots: [], max_points: 1, transfers: [], unassigned_assignments: [], spread_before: 0, spread_after: 0 }
  end
end
