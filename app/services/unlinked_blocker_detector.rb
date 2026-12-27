class UnlinkedBlockerDetector
  KEYWORDS = /\b(blocked by|waiting on|depends on)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    open_issues = @project.issues.where.not(column_id: done_col_id).includes(:issue_dependencies).to_a

    suspects = open_issues.select do |issue|
      next false if issue.issue_dependencies.any?

      text = "#{issue.title} #{issue.description}"
      text.match?(KEYWORDS)
    end

    { suspects: suspects, count: suspects.size }
  end
end
