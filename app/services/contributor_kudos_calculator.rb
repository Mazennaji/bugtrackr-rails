class ContributorKudosCalculator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, days_window: 30)
    @project = project
    @days_window = days_window.to_i.clamp(7, 180)
  end

  def call
    since = @days_window.days.ago
    issues = @project.issues.includes(:column, :assignee, comments: [ :user, :reactions ]).where("issues.updated_at >= ?", since).to_a

    scores = Hash.new { |h, k| h[k] = { user: nil, shipped: 0, comments: 0, reactions_received: 0, points: 0 } }

    issues.each do |issue|
      if done_column?(issue.column) && issue.assignee
        entry = scores[issue.assignee.id]
        entry[:user] = issue.assignee
        entry[:shipped] += 1
        entry[:points] += 5
      end

      issue.comments.each do |comment|
        next if comment.created_at < since || comment.user.nil?

        entry = scores[comment.user.id]
        entry[:user] = comment.user
        entry[:comments] += 1
        rx = comment.reactions.size
        entry[:reactions_received] += rx
        entry[:points] += 1 + (rx * 2)
      end
    end

    leaderboard = scores.values.select { |v| v[:user].present? }.sort_by { |v| -v[:points] }

    {
      days_window: @days_window,
      leaderboard: leaderboard,
      markdown: build_shoutout_markdown(leaderboard)
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def build_shoutout_markdown(leaderboard)
    lines = [ "# Team Shoutouts: #{@project.name} (Last #{@days_window} Days)", "" ]
    if leaderboard.empty?
      lines << "No contributor activity recorded in this window."
    else
      leaderboard.first(5).each_with_index do |row, idx|
        lines << "#{idx + 1}. **#{row[:user].name}** (#{row[:points]} pts) — #{row[:shipped]} shipped, #{row[:comments]} comments, #{row[:reactions_received]} reactions"
      end
    end
    lines.join("\n")
  end
end
