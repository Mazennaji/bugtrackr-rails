class BacklogAgeAnalyzer
  def initialize(project:)
    @project = project
  end

  def call
    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    backlog = @project.issues.where.not(column_id: done_col_id).where(sprint_id: nil).order(:created_at).to_a

    now = Time.current
    ages = backlog.map { |i| ((now - i.created_at) / 1.day).round(1) }
    avg_age = ages.any? ? (ages.sum / ages.size).round(1) : 0.0
    max_age = ages.max || 0.0

    rows = backlog.first(25).zip(ages).map { |issue, age| { issue: issue, age_days: age } }
    { count: backlog.size, avg_age_days: avg_age, max_age_days: max_age, rows: rows }
  end
end
