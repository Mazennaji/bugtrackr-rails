class MilestoneComparator
  EFFORT_POINTS = {
    "critical" => 5,
    "high" => 3,
    "medium" => 2,
    "low" => 1
  }.freeze

  def initialize(project:, sprint_a:, sprint_b:)
    @project = project
    @sprint_a = sprint_a
    @sprint_b = sprint_b
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil

    snap_a = snapshot_for(@sprint_a, done_col_id)
    snap_b = snapshot_for(@sprint_b, done_col_id)

    {
      left: snap_a,
      right: snap_b,
      deltas: {
        total_issues: snap_b[:total_issues] - snap_a[:total_issues],
        completed_issues: snap_b[:completed_issues] - snap_a[:completed_issues],
        completion_pct: snap_b[:completion_pct] - snap_a[:completion_pct],
        completed_points: snap_b[:completed_points] - snap_a[:completed_points],
        logged_hours: (snap_b[:logged_hours] - snap_a[:logged_hours]).round(1),
        contributors: snap_b[:contributor_count] - snap_a[:contributor_count]
      },
      priority_comparison: Issue::PRIORITIES.reverse.map do |prio|
        {
          priority: prio,
          left_count: snap_a[:priority_counts][prio].to_i,
          right_count: snap_b[:priority_counts][prio].to_i,
          delta: snap_b[:priority_counts][prio].to_i - snap_a[:priority_counts][prio].to_i
        }
      end
    }
  end

  private

  def snapshot_for(sprint, done_col_id)
    issues = sprint.issues.includes(:worklogs, :labels).to_a
    done_issues = issues.select { |i| done_col_id && i.column_id == done_col_id }
    total_pts = issues.sum { |i| EFFORT_POINTS.fetch(i.priority.to_s, 2) }
    done_pts = done_issues.sum { |i| EFFORT_POINTS.fetch(i.priority.to_s, 2) }
    logged_mins = issues.sum { |i| i.worklogs.sum(&:minutes) }
    contributors = issues.filter_map(&:assignee_id).uniq

    prio_counts = Issue::PRIORITIES.each_with_object({}) { |p, h| h[p] = 0 }
    issues.each { |i| prio_counts[i.priority] = prio_counts[i.priority].to_i + 1 if prio_counts.key?(i.priority) }

    {
      sprint: sprint,
      total_issues: issues.size,
      completed_issues: done_issues.size,
      completion_pct: issues.any? ? ((done_issues.size.to_f / issues.size) * 100).round : 0,
      total_points: total_pts,
      completed_points: done_pts,
      logged_hours: (logged_mins / 60.0).round(1),
      contributor_count: contributors.size,
      priority_counts: prio_counts
    }
  end
end
