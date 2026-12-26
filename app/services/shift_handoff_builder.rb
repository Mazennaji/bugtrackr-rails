class ShiftHandoffBuilder
  def initialize(project:, hours_window: 16)
    @project = project
    @hours_window = hours_window.to_i.clamp(4, 72)
  end

  def call
    since = @hours_window.hours.ago
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil

    issues = @project.issues.includes(:column, :assignee).to_a
    new_urgent = issues.select { |i| i.created_at >= since && i.priority.in?(%w[critical high]) }
    shipped_shift = issues.select { |i| done_col_id && i.column_id == done_col_id && i.updated_at >= since }

    transitions = Activity.joins(issue: :column)
                          .where(columns: { project_id: @project.id }, action: %w[moved assigned])
                          .where("activities.created_at >= ?", since)
                          .includes(:user, :issue)
                          .recent
                          .limit(20)
                          .to_a

    active_blockers = IssueDependency.joins(issue: :column)
                                     .where(columns: { project_id: @project.id })
                                     .includes(issue: :assignee, blocker: [ :column, :assignee ])
                                     .reject { |d| done_col_id && d.blocker.column_id == done_col_id }

    open_questions = Comment.joins(issue: :column)
                            .where(columns: { project_id: @project.id })
                            .where("comments.created_at >= ?", since)
                            .includes(:user, :issue)
                            .order(created_at: :desc)
                            .select { |c| c.body.to_s.include?("?") }
                            .first(12)

    data = {
      hours_window: @hours_window,
      since_time: since,
      new_urgent: new_urgent,
      shipped_shift: shipped_shift,
      transitions: transitions,
      active_blockers: active_blockers,
      open_questions: open_questions
    }

    data.merge(markdown: render_markdown(data))
  end

  private

  def render_markdown(data)
    lines = [
      "# Shift & Timezone Handoff Pack: #{@project.name}",
      "",
      "- **Window:** Last #{data[:hours_window]} hours (since #{data[:since_time].strftime('%Y-%m-%d %H:%M UTC')})",
      "- **New High/Critical Arrivals:** #{data[:new_urgent].size}",
      "- **Completed During Shift:** #{data[:shipped_shift].size}",
      "- **Active Unresolved Blockers:** #{data[:active_blockers].size}",
      "",
      "## 1. Incoming Urgent Arrivals"
    ]

    if data[:new_urgent].any?
      data[:new_urgent].each do |i|
        lines << "- **##{i.id}** [#{i.priority.upcase}] #{i.title} (Stage: #{i.column.name}, Owner: #{i.assignee&.name || 'Unassigned'})"
      end
    else
      lines << "- Zero new high or critical arrivals during this shift."
    end

    lines << ""
    lines << "## 2. Active Blockers Needing Follow-Up"
    if data[:active_blockers].any?
      data[:active_blockers].first(10).each do |dep|
        lines << "- **##{dep.blocker_id}** (#{dep.blocker.title}) is blocking **##{dep.issue_id}** (#{dep.issue.title})"
      end
    else
      lines << "- No unresolved dependency blockers."
    end

    lines << ""
    lines << "## 3. Recent Discussion Questions"
    if data[:open_questions].any?
      data[:open_questions].each do |c|
        lines << "- **##{c.issue_id}** (#{c.user.name}): #{c.body.to_s.tr("\n", ' ')[0, 140]}"
      end
    else
      lines << "- No open questions posted during this window."
    end

    lines.join("\n")
  end
end
