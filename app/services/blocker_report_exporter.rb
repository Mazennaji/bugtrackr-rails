class BlockerReportExporter
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column, :blockers).reject { |i| done_column?(i.column) }
    blocked = open_issues.select { |i| i.blockers.any? }

    lines = [ "# Blocker Report: #{@project.name}", "", "Total Blocked Open Issues: #{blocked.size}", "" ]
    blocked.each do |issue|
      blocker_list = issue.blockers.map { |b| "##{b.id} #{b.title}" }.join(", ")
      lines << "- ##{issue.id} #{issue.title} — blocked by: #{blocker_list}"
    end

    {
      blocked_count: blocked.size,
      blocked_issues: blocked,
      markdown: lines.join("\n")
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
