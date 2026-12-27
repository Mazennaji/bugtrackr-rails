class CommitmentRatioCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.where(status: "completed").includes(issues: :column).order(created_at: :desc).limit(8).to_a

    rows = sprints.map do |sprint|
      total = sprint.issues.size
      done = sprint.issues.count { |i| done_column?(i.column) }
      ratio = total.zero? ? 0.0 : ((done.to_f / total) * 100).round(1)
      {
        sprint: sprint,
        committed: total,
        delivered: done,
        ratio_pct: ratio
      }
    end

    avg_ratio = rows.empty? ? 0.0 : (rows.sum { |r| r[:ratio_pct] } / rows.size).round(1)

    {
      sprint_count: rows.size,
      avg_ratio_pct: avg_ratio,
      over_committed: rows.any? && avg_ratio < 70.0,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
