class WeekdayThroughputAnalyzer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i
  DAYS = %w[Monday Tuesday Wednesday Thursday Friday Saturday Sunday].freeze

  def initialize(project:)
    @project = project
  end

  def call
    done_issues = @project.issues.includes(:column).select { |i| done_column?(i.column) }
    counts = DAYS.index_with { 0 }

    done_issues.each do |issue|
      day_name = issue.updated_at.utc.strftime("%A")
      counts[day_name] += 1 if counts.key?(day_name)
    end

    peak_day, peak_count = counts.max_by { |_, c| c }

    {
      total_done: done_issues.size,
      peak_day: peak_day,
      peak_count: peak_count,
      by_day: counts
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
