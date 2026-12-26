class ComplexityEstimator
  FIBONACCI_TIERS = [
    { max_raw: 2, points: 1, label: "1 pt (Trivial)", color: "#22c55e" },
    { max_raw: 4, points: 2, label: "2 pts (Small)", color: "#14b8a6" },
    { max_raw: 6, points: 3, label: "3 pts (Standard)", color: "#3b82f6" },
    { max_raw: 9, points: 5, label: "5 pts (Substantial)", color: "#eab308" },
    { max_raw: 13, points: 8, label: "8 pts (Large)", color: "#f97316" },
    { max_raw: Float::INFINITY, points: 13, label: "13 pts (Epic / Split)", color: "#ef4444" }
  ].freeze

  def initialize(project:)
    @project = project
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    open_issues = @project.issues
                          .includes(:column, :assignee, :subtasks, :comments)
                          .reject { |i| done_col_id && i.column_id == done_col_id }

    dep_counts = count_dependencies(open_issues.map(&:id))

    rows = open_issues.map do |issue|
      estimate_row(issue, dep_counts[issue.id].to_i)
    end.sort_by { |r| [ -r[:points], -r[:raw_score], r[:issue].id ] }

    total_points = rows.sum { |r| r[:points] }
    epic_rows = rows.select { |r| r[:points] >= 8 }

    {
      open_count: rows.size,
      total_points: total_points,
      epic_count: epic_rows.size,
      splittable_count: rows.count { |r| r[:open_subtasks] >= 2 },
      rows: rows
    }
  end

  def split_subtasks!(issue, actor:)
    pending = issue.subtasks.where(completed: false).to_a
    return [] if pending.empty?

    entry_col = @project.columns.order(:position).first || issue.column
    spawned = []

    ActiveRecord::Base.transaction do
      pending.each do |subtask|
        child = entry_col.issues.create!(
          title: subtask.title,
          description: "Split from parent Issue ##{issue.id}: #{issue.title}",
          priority: issue.priority == "critical" ? "high" : issue.priority,
          assignee_id: issue.assignee_id,
          sprint_id: issue.sprint_id
        )
        issue.issue_dependencies.create!(blocker: child)
        child.record_activity!(
          user: actor,
          action: "created",
          metadata: { split_from: issue.id }
        )
        subtask.update!(completed: true)
        spawned << child
      end

      issue.record_activity!(
        user: actor,
        action: "updated",
        metadata: { split_children: spawned.size }
      )
    end

    spawned
  end

  private

  def count_dependencies(issue_ids)
    return {} if issue_ids.empty?

    counts = Hash.new(0)
    IssueDependency.where(issue_id: issue_ids).or(IssueDependency.where(blocker_id: issue_ids)).each do |d|
      counts[d.issue_id] += 1
      counts[d.blocker_id] += 1
    end
    counts
  end

  def estimate_row(issue, dep_degree)
    raw = 1
    drivers = []

    case issue.priority
    when "critical"
      raw += 4
      drivers << "Critical priority"
    when "high"
      raw += 2
      drivers << "High priority"
    when "medium"
      raw += 1
    end

    sub_n = issue.subtasks.size
    open_sub_n = issue.subtasks.count { |s| !s.completed? }
    if sub_n >= 4
      raw += 4
      drivers << "#{sub_n} subtasks"
    elsif sub_n >= 2
      raw += 2
      drivers << "#{sub_n} subtasks"
    end

    if dep_degree.positive?
      raw += [ dep_degree * 2, 5 ].min
      drivers << "#{dep_degree} dependency links"
    end

    if issue.description.to_s.length > 350
      raw += 2
      drivers << "Detailed specification"
    end

    if issue.comments.size >= 4
      raw += 2
      drivers << "#{issue.comments.size} comments"
    end

    tier = FIBONACCI_TIERS.find { |t| raw <= t[:max_raw] } || FIBONACCI_TIERS.last

    {
      issue: issue,
      raw_score: raw,
      points: tier[:points],
      tier_label: tier[:label],
      color: tier[:color],
      open_subtasks: open_sub_n,
      drivers: drivers.presence || [ "Compact scope" ]
    }
  end
end
