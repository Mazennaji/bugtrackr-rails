class OverdueDigestBuilder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, now: Time.current)
    @project = project
    @now = now
  end

  def call
    overdue = @project.issues
                      .includes(:column, :assignee)
                      .where("due_date IS NOT NULL AND due_date < ?", @now)
                      .reject { |i| done_column?(i.column) }
                      .sort_by(&:due_date)

    entries = overdue.map do |issue|
      days_late = ((@now - issue.due_date) / 1.day).round(1)
      bucket = if days_late > 7
                 "7+ days"
      elsif days_late > 3
                 "4-7 days"
      else
                 "1-3 days"
      end

      {
        issue: issue,
        days_late: days_late,
        bucket: bucket
      }
    end

    {
      overdue_count: entries.size,
      entries: entries,
      markdown: build_markdown(entries)
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def build_markdown(entries)
    lines = [ "# Overdue Digest: #{@project.name}", "", "Total Overdue: #{entries.size}", "" ]
    entries.each do |e|
      owner = e[:issue].assignee ? e[:issue].assignee.name : "Unassigned"
      lines << "- ##{e[:issue].id} #{e[:issue].title} (#{e[:days_late]}d late, #{owner})"
    end
    lines.join("\n")
  end
end
