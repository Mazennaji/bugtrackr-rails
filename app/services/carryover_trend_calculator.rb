class CarryoverTrendCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.where(status: %w[completed active]).includes(issues: :column).order(created_at: :desc).limit(6).to_a
    rows = sprints.map do |sprint|
      total = sprint.issues.size
      incomplete = sprint.issues.count { |i| !done_column?(i.column) }
      pct = total.zero? ? 0.0 : ((incomplete.to_f / total) * 100).round(1)
      { sprint: sprint, total: total, incomplete: incomplete, carryover_pct: pct }
    end

    avg_pct = rows.empty? ? 0.0 : (rows.sum { |r| r[:carryover_pct] } / rows.size).round(1)

    {
      sprint_count: rows.size,
      avg_carryover_pct: avg_pct,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
