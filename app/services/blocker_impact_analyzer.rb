class BlockerImpactAnalyzer
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    issues = @project.issues.includes(:column, :assignee, :blockers, :blocking_issues).to_a
    open_issues = issues.reject { |i| done_column?(i.column) }
    open_ids = open_issues.map(&:id).to_set

    super_blockers = open_issues.map do |issue|
      downstream = issue.blocking_issues.select { |b| open_ids.include?(b.id) }
      next if downstream.empty?

      {
        issue: issue,
        downstream_count: downstream.size,
        downstream_issues: downstream
      }
    end.compact.sort_by { |entry| -entry[:downstream_count] }

    blocked_issues = open_issues.select do |issue|
      issue.blockers.any? { |b| open_ids.include?(b.id) }
    end

    cycles = detect_cycles(open_issues)

    {
      total_open: open_issues.size,
      blocked_count: blocked_issues.size,
      super_blockers: super_blockers,
      blocked_issues: blocked_issues,
      cycles: cycles
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def detect_cycles(open_issues)
    cycles = []
    open_issues.each do |issue|
      issue.blockers.each do |blocker|
        if blocker.blockers.any? { |bb| bb.id == issue.id }
          pair = [ issue.id, blocker.id ].sort
          cycles << pair unless cycles.include?(pair)
        end
      end
    end
    cycles
  end
end
