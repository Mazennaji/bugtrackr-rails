class BacklogGroomingInspector
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    backlog = @project.issues
                      .where(sprint_id: nil)
                      .includes(:column, :assignee, :labels)
                      .reject { |i| done_column?(i.column) }

    audited = backlog.map do |issue|
      gaps = []
      gaps << "Missing description" if issue.description.to_s.strip.blank?
      gaps << "Missing priority" if issue.priority.blank?
      gaps << "Unassigned" if issue.assignee_id.nil?
      gaps << "No labels" if issue.labels.empty?

      {
        issue: issue,
        gaps: gaps,
        ready: gaps.empty?
      }
    end.sort_by { |e| -e[:gaps].size }

    ready_count = audited.count { |e| e[:ready] }
    total = audited.size
    readiness_pct = total.zero? ? 100.0 : ((ready_count.to_f / total) * 100).round(1)

    {
      total_backlog: total,
      ready_count: ready_count,
      needs_grooming_count: total - ready_count,
      readiness_pct: readiness_pct,
      entries: audited
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
