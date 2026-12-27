class VelocityBandCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    completed_sprints = @project.sprints.where(status: "completed").includes(issues: :column).order(created_at: :desc).limit(6).to_a
    counts = completed_sprints.map do |sprint|
      {
        sprint: sprint,
        completed_count: sprint.issues.count { |i| done_column?(i.column) }
      }
    end

    values = counts.map { |c| c[:completed_count] }
    if values.empty?
      min_v = 0
      max_v = 0
      avg_v = 0.0
      rolling3 = 0.0
    else
      min_v = values.min
      max_v = values.max
      avg_v = (values.sum.to_f / values.size).round(1)
      recent3 = values.first(3)
      rolling3 = (recent3.sum.to_f / recent3.size).round(1)
    end

    {
      sprint_count: counts.size,
      min_velocity: min_v,
      avg_velocity: avg_v,
      max_velocity: max_v,
      rolling_3_avg: rolling3,
      history: counts
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
