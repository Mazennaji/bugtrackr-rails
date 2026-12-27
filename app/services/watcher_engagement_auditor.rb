class WatcherEngagementAuditor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    issues = @project.issues.includes(:column, :watchers).to_a
    open_issues = issues.reject { |i| done_column?(i.column) }
    closed_issues = issues.select { |i| done_column?(i.column) }

    blind_spots = open_issues.select { |i| %w[critical high].include?(i.priority) && i.watchers.empty? }
    closed_with_watchers = closed_issues.select { |i| i.watchers.any? }

    {
      total_open: open_issues.size,
      blind_spot_count: blind_spots.size,
      closed_noisy_count: closed_with_watchers.size,
      blind_spots: blind_spots,
      closed_with_watchers: closed_with_watchers
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
