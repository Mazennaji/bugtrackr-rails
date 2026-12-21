class ProjectBenchmarker
  DIMENSIONS = [
    { key: :completion_score, label: "Completion" },
    { key: :schedule_score, label: "On-Schedule" },
    { key: :ownership_score, label: "Ownership" },
    { key: :checklist_score, label: "Checklists" },
    { key: :momentum_score, label: "14d Momentum" }
  ].freeze

  def initialize(team:)
    @team = team
  end

  def call
    return empty_result unless @team

    projects = @team.projects.includes(:columns, issues: :subtasks).order(:name).to_a
    return empty_result if projects.empty?

    rows = projects.map { |project| score_project(project) }
                   .sort_by { |r| [ -r[:composite_score], r[:project].name ] }

    rows.each_with_index { |r, idx| r[:rank] = idx + 1 }
    team_avg = (rows.sum { |r| r[:composite_score] }.to_f / rows.size).round(1)

    {
      dimensions: DIMENSIONS,
      project_count: rows.size,
      team_average: team_avg,
      top_project: rows.first[:project],
      rows: rows
    }
  end

  private

  def score_project(project)
    cols = project.columns.sort_by(&:position)
    done_col_id = cols.size > 1 ? cols.last.id : nil
    issues = project.issues.to_a
    done_issues, open_issues = issues.partition { |i| done_col_id && i.column_id == done_col_id }

    completion_score = issues.any? ? ((done_issues.size.to_f / issues.size) * 100).round : 100

    overdue_open = open_issues.count { |i| i.due_date.present? && i.due_date < Time.current }
    schedule_score = open_issues.any? ? (100 - ((overdue_open.to_f / open_issues.size) * 100)).round.clamp(0, 100) : 100

    owned_open = open_issues.count { |i| i.assignee_id.present? }
    ownership_score = open_issues.any? ? ((owned_open.to_f / open_issues.size) * 100).round : 100

    all_subtasks = issues.flat_map(&:subtasks)
    checklist_score = if all_subtasks.any?
      ((all_subtasks.count(&:completed?).to_f / all_subtasks.size) * 100).round
    else
      100
    end

    recent_events = Activity.joins(issue: :column)
                            .where(columns: { project_id: project.id })
                            .where("activities.created_at >= ?", 14.days.ago)
                            .count
    momentum_score = [ recent_events * 8, 100 ].min

    composite = (
      (completion_score * 0.25) +
      (schedule_score * 0.25) +
      (ownership_score * 0.20) +
      (checklist_score * 0.15) +
      (momentum_score * 0.15)
    ).round

    {
      project: project,
      total_issues: issues.size,
      open_count: open_issues.size,
      done_count: done_issues.size,
      completion_score: completion_score,
      schedule_score: schedule_score,
      ownership_score: ownership_score,
      checklist_score: checklist_score,
      momentum_score: momentum_score,
      composite_score: composite,
      grade: grade_for(composite)
    }
  end

  def grade_for(score)
    if score >= 88 then "A"
    elsif score >= 75 then "B"
    elsif score >= 60 then "C"
    else "D"
    end
  end

  def empty_result
    { dimensions: DIMENSIONS, project_count: 0, team_average: 0.0, top_project: nil, rows: [] }
  end
end
