class LoadBalanceCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    members = @team ? @team.users.order(:name).to_a : []
    open_issues = @project.issues.includes(:column).reject { |i| done_column?(i.column) }

    rows = members.map do |user|
      count = open_issues.count { |i| i.assignee_id == user.id }
      { user: user, open_count: count }
    end.sort_by { |r| -r[:open_count] }

    counts = rows.map { |r| r[:open_count] }
    spread = counts.empty? ? 0 : (counts.max - counts.min)
    fairness = if counts.empty? || counts.sum.zero?
                 100.0
    else
                 ([ 100.0 - (spread * 12.5), 0.0 ].max).round(1)
    end

    {
      member_count: members.size,
      spread: spread,
      fairness_score: fairness,
      rows: rows
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
