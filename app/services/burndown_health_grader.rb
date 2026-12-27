class BurndownHealthGrader
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprint = @project.sprints.where(status: "active").order(created_at: :desc).first || @project.sprints.order(created_at: :desc).first
    return empty_result unless sprint

    issues = @project.issues.where(sprint_id: sprint.id).includes(:column).to_a
    total = issues.size
    done = issues.count { |i| done_column?(i.column) }
    pct = total.zero? ? 100.0 : ((done.to_f / total) * 100).round(1)

    grade = case pct
    when 85..100 then "A"
    when 70...85 then "B"
    when 50...70 then "C"
    when 30...50 then "D"
    else "F"
    end

    {
      sprint: sprint,
      total: total,
      done: done,
      completion_pct: pct,
      grade: grade
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def empty_result
    { sprint: nil, total: 0, done: 0, completion_pct: 0.0, grade: "N/A" }
  end
end
