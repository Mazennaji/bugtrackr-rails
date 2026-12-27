class CapacityHeatmapBuilder
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    members = @team ? @team.users.order(:name).to_a : []
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }

    rows = members.map do |user|
      mine = open_issues.select { |i| i.assignee_id == user.id }
      {
        user: user,
        total: mine.size,
        critical: mine.count { |i| i.priority == "critical" },
        high: mine.count { |i| i.priority == "high" },
        medium: mine.count { |i| i.priority == "medium" },
        low: mine.count { |i| i.priority == "low" }
      }
    end.sort_by { |r| -r[:total] }

    {
      member_count: rows.size,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
