class CrunchRadarAnalyzer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, days_ahead: 30)
    @project = project
    @days_ahead = days_ahead.to_i.clamp(7, 180)
  end

  def call
    cutoff = @days_ahead.days.from_now
    upcoming = @project.issues
                       .includes(:column)
                       .where("due_date IS NOT NULL AND due_date >= ? AND due_date <= ?", Time.current.beginning_of_day, cutoff)
                       .reject { |i| done_column?(i.column) }

    by_day = upcoming.group_by { |i| i.due_date.to_date }
                     .map { |date, list| { date: date, count: list.size, issues: list, crunch: list.size >= 3 } }
                     .sort_by { |d| d[:date] }

    {
      days_ahead: @days_ahead,
      crunch_days: by_day.count { |d| d[:crunch] },
      days: by_day
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
