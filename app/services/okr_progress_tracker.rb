class OkrProgressTracker
  def initialize(project:)
    @project = project
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    issues = @project.issues.includes(:labels, :subtasks, :worklogs).to_a

    milestone_objectives = build_sprint_objectives(issues, done_col_id)
    workstream_objectives = build_label_objectives(issues, done_col_id)
    all_objectives = milestone_objectives + workstream_objectives

    overall_progress = if all_objectives.any?
      (all_objectives.sum { |o| o[:progress_pct] }.to_f / all_objectives.size).round
    else
      0
    end

    {
      overall_progress_pct: overall_progress,
      objective_count: all_objectives.size,
      on_track_count: all_objectives.count { |o| o[:confidence] == "On Track" },
      at_risk_count: all_objectives.count { |o| o[:confidence] != "On Track" },
      milestone_objectives: milestone_objectives,
      workstream_objectives: workstream_objectives
    }
  end

  private

  def build_sprint_objectives(issues, done_col_id)
    @project.sprints.order(created_at: :desc).map do |sprint|
      scoped = issues.select { |i| i.sprint_id == sprint.id }
      evaluate_objective(
        title: sprint.name,
        subtitle: sprint.goal.presence || "Sprint delivery objective (#{sprint.status})",
        badge: sprint.status.capitalize,
        color: "#3b82f6",
        scoped_issues: scoped,
        done_col_id: done_col_id
      )
    end
  end

  def build_label_objectives(issues, done_col_id)
    @project.labels.order(:name).filter_map do |label|
      scoped = issues.select { |i| i.labels.any? { |l| l.id == label.id } }
      next if scoped.empty?

      evaluate_objective(
        title: "#{label.name} Workstream",
        subtitle: "Strategic label stream across #{scoped.size} deliverables",
        badge: "Workstream",
        color: label.color,
        scoped_issues: scoped,
        done_col_id: done_col_id
      )
    end
  end

  def evaluate_objective(title:, subtitle:, badge:, color:, scoped_issues:, done_col_id:)
    total = scoped_issues.size
    done_n = scoped_issues.count { |i| done_col_id && i.column_id == done_col_id }
    overdue_n = scoped_issues.count do |i|
      !(done_col_id && i.column_id == done_col_id) && i.due_date.present? && i.due_date < Time.current
    end
    urgent_done = scoped_issues.count { |i| done_col_id && i.column_id == done_col_id && i.priority.in?(%w[critical high]) }
    urgent_total = scoped_issues.count { |i| i.priority.in?(%w[critical high]) }

    subtasks = scoped_issues.flat_map(&:subtasks)
    subtasks_done = subtasks.count(&:completed?)
    hours_logged = (scoped_issues.sum { |i| i.worklogs.sum(&:minutes) } / 60.0).round(1)

    progress_pct = total.positive? ? ((done_n.to_f / total) * 100).round : 0
    confidence, conf_color = if overdue_n >= 2
      [ "Off Track", "#ef4444" ]
    elsif overdue_n == 1 || (total.positive? && progress_pct < 25 && urgent_total >= 3)
      [ "At Risk", "#f59e0b" ]
    else
      [ "On Track", "#22c55e" ]
    end

    key_results = [
      { label: "Deliverables Shipped", current: done_n, target: total, pct: progress_pct },
      {
        label: "High/Critical Outcomes",
        current: urgent_done,
        target: urgent_total,
        pct: urgent_total.positive? ? ((urgent_done.to_f / urgent_total) * 100).round : 100
      },
      {
        label: "Checklist Milestones",
        current: subtasks_done,
        target: subtasks.size,
        pct: subtasks.any? ? ((subtasks_done.to_f / subtasks.size) * 100).round : 100
      }
    ]

    {
      title: title,
      subtitle: subtitle,
      badge: badge,
      color: color,
      progress_pct: progress_pct,
      confidence: confidence,
      confidence_color: conf_color,
      overdue_count: overdue_n,
      hours_logged: hours_logged,
      key_results: key_results
    }
  end
end
