class SubtaskBottleneckFinder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, min_unchecked: 3)
    @project = project
    @min_unchecked = min_unchecked.to_i.clamp(1, 20)
  end

  def call
    open_issues = @project.issues.includes(:column, :subtasks).reject { |i| done_column?(i.column) }
    bottlenecks = open_issues.filter_map do |issue|
      unchecked = issue.subtasks.count { |st| !st.completed }
      next if unchecked < @min_unchecked

      { issue: issue, unchecked_count: unchecked, total_count: issue.subtasks.size }
    end.sort_by { |e| -e[:unchecked_count] }

    {
      min_unchecked: @min_unchecked,
      bottleneck_count: bottlenecks.size,
      bottlenecks: bottlenecks
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
