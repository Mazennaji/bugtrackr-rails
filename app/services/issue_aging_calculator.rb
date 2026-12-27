class IssueAgingCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, now: Time.current)
    @project = project
    @now = now
  end

  def call
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }
    buckets = {
      "0-3 days" => 0,
      "4-7 days" => 0,
      "8-14 days" => 0,
      "15-30 days" => 0,
      "30+ days" => 0
    }

    open_issues.each do |issue|
      days = ((@now - issue.created_at) / 1.day).to_f
      if days <= 3
        buckets["0-3 days"] += 1
      elsif days <= 7
        buckets["4-7 days"] += 1
      elsif days <= 14
        buckets["8-14 days"] += 1
      elsif days <= 30
        buckets["15-30 days"] += 1
      else
        buckets["30+ days"] += 1
      end
    end

    {
      total_open: open_issues.size,
      buckets: buckets
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
