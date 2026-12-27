class BlockerChainDepthCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    open_issues = @project.issues.includes(:column, :blockers).reject { |i| done_column?(i.column) }
    open_map = open_issues.index_by(&:id)
    memo = {}

    depths = open_issues.map do |issue|
      { issue: issue, depth: depth_for(issue.id, open_map, memo, Set.new) }
    end.select { |e| e[:depth].positive? }.sort_by { |e| -e[:depth] }

    {
      max_depth: depths.first ? depths.first[:depth] : 0,
      chained_count: depths.size,
      chains: depths
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def depth_for(issue_id, open_map, memo, visiting)
    return memo[issue_id] if memo.key?(issue_id)
    return 0 if visiting.include?(issue_id)

    issue = open_map[issue_id]
    return 0 unless issue

    visiting.add(issue_id)
    blocker_depths = issue.blockers.filter_map do |b|
      next unless open_map.key?(b.id)

      1 + depth_for(b.id, open_map, memo, visiting)
    end
    visiting.delete(issue_id)

    memo[issue_id] = blocker_depths.max || 0
  end
end
