class LabelHeatmapBuilder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    labels = @project.labels.includes(issues: :column).order(:name).to_a
    rows = labels.map do |label|
      open_issues = label.issues.reject { |i| done_column?(i.column) }
      {
        label: label,
        total: open_issues.size,
        critical: open_issues.count { |i| i.priority == "critical" },
        high: open_issues.count { |i| i.priority == "high" },
        medium: open_issues.count { |i| i.priority == "medium" },
        low: open_issues.count { |i| i.priority == "low" }
      }
    end.sort_by { |r| -r[:total] }

    {
      label_count: rows.size,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
