class PersonalReviewCompiler
  def initialize(user:, days_window: 30)
    @user = user
    @days_window = days_window.to_i.clamp(7, 180)
  end

  def call
    since = @days_window.days.ago
    projects = Project.where(team_id: @user.team_ids).includes(:columns, :team).to_a
    done_col_ids = projects.filter_map do |proj|
      cols = proj.columns.sort_by(&:position)
      cols.size > 1 ? cols.last.id : nil
    end.to_set

    assigned = Issue.joins(:column)
                    .where(columns: { project_id: projects.map(&:id) }, assignee_id: @user.id)
                    .includes(:subtasks, column: :project)
                    .to_a

    shipped = assigned.select { |i| done_col_ids.include?(i.column_id) && i.updated_at >= since }
    in_flight = assigned.reject { |i| done_col_ids.include?(i.column_id) }
    high_impact = shipped.select { |i| i.priority.in?(%w[critical high]) }
    checked_subtasks = assigned.sum { |i| i.subtasks.count { |st| st.completed? && st.updated_at >= since } }

    worklogs = Worklog.where(user_id: @user.id).where("logged_at >= ?", since).includes(issue: { column: :project }).to_a
    logged_hours = (worklogs.sum(&:minutes) / 60.0).round(1)
    comments = @user.comments.where("created_at >= ?", since).includes(issue: { column: :project }).order(created_at: :desc).to_a
    event_count = Activity.where(user_id: @user.id).where("created_at >= ?", since).count

    by_project = projects.filter_map do |proj|
      proj_shipped = shipped.count { |i| i.column.project_id == proj.id }
      proj_open = in_flight.count { |i| i.column.project_id == proj.id }
      proj_mins = worklogs.select { |w| w.issue.column.project_id == proj.id }.sum(&:minutes)
      next if proj_shipped.zero? && proj_open.zero? && proj_mins.zero?

      {
        project: proj,
        shipped_count: proj_shipped,
        open_count: proj_open,
        hours: (proj_mins / 60.0).round(1)
      }
    end

    summary = {
      days_window: @days_window,
      since_date: since.to_date,
      shipped: shipped,
      high_impact: high_impact,
      in_flight: in_flight,
      checked_subtasks: checked_subtasks,
      logged_hours: logged_hours,
      comment_count: comments.size,
      recent_comments: comments.first(8),
      event_count: event_count,
      by_project: by_project
    }

    summary.merge(markdown: build_markdown(summary))
  end

  private

  def build_markdown(data)
    lines = [
      "# Personal Impact & 1:1 Self-Review: #{@user.name}",
      "",
      "- **Window:** Last #{data[:days_window]} days (since #{data[:since_date].strftime('%Y-%m-%d')})",
      "- **Completed Deliverables:** #{data[:shipped].size} (#{data[:high_impact].size} high/critical priority)",
      "- **Checklist Subtasks Completed:** #{data[:checked_subtasks]}",
      "- **Logged Engineering Effort:** #{data[:logged_hours]}h",
      "- **Discussion Reviews & Comments:** #{data[:comment_count]}",
      "- **Total Workflow Actions:** #{data[:event_count]}",
      "",
      "## Key Completed Deliverables"
    ]

    if data[:shipped].any?
      data[:shipped].each do |issue|
        lines << "- **##{issue.id}** [#{issue.priority.to_s.upcase}] #{issue.title} (#{issue.column.project.name})"
      end
    else
      lines << "- No completed issues recorded in this window."
    end

    lines << ""
    lines << "## Active In-Flight Ownership"
    if data[:in_flight].any?
      data[:in_flight].first(15).each do |issue|
        lines << "- **##{issue.id}** [#{issue.column.name}] #{issue.title} (#{issue.column.project.name})"
      end
    else
      lines << "- No active open issues currently assigned."
    end

    lines << ""
    lines << "## Impact by Project"
    if data[:by_project].any?
      data[:by_project].each do |row|
        lines << "- **#{row[:project].name}**: #{row[:shipped_count]} shipped, #{row[:open_count]} active, #{row[:hours]}h logged"
      end
    else
      lines << "- No project activity recorded in this window."
    end

    lines.join("\n")
  end
end
