class VelocityConsistencyScorer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.where(status: "completed").includes(issues: :column).order(created_at: :desc).limit(6).to_a
    counts = sprints.map { |s| s.issues.count { |i| done_column?(i.column) } }

    if counts.size < 2
      return {
        sprint_count: counts.size,
        avg: counts.first.to_f,
        consistency_score: 100.0,
        counts: counts
      }
    end

    avg = counts.sum.to_f / counts.size
    variance = counts.sum { |c| (c - avg)**2 } / counts.size
    stddev = Math.sqrt(variance)
    cv = avg.zero? ? 0.0 : (stddev / avg)
    score = ([ 100.0 - (cv * 100.0), 0.0 ].max).round(1)

    {
      sprint_count: counts.size,
      avg: avg.round(1),
      consistency_score: score,
      counts: counts
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
