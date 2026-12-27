class VelocityMovingAverageCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.where(status: "completed").includes(issues: :column).order(created_at: :desc).limit(5).to_a
    counts = sprints.map { |s| s.issues.count { |i| done_column?(i.column) } }

    ma3 = counts.first(3).empty? ? 0.0 : (counts.first(3).sum.to_f / counts.first(3).size).round(1)
    ma5 = counts.empty? ? 0.0 : (counts.sum.to_f / counts.size).round(1)

    {
      sprint_count: counts.size,
      ma3: ma3,
      ma5: ma5,
      counts: counts
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
