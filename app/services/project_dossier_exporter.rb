class ProjectDossierExporter
  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    issues = @project.issues.includes(:column, :assignee, :labels, :sprint).to_a
    done_issues, open_issues = issues.partition { |i| done_col_id && i.column_id == done_col_id }

    total_minutes = Worklog.joins(issue: :column).where(columns: { project_id: @project.id }).sum(:minutes)
    sprints = @project.sprints.order(created_at: :desc).to_a
    labels = @project.labels.includes(:issues).order(:name).to_a
    members = @team ? @team.team_members.includes(:user).order(:role).to_a : []
    urgent_open = open_issues.select { |i| i.priority.in?(%w[critical high]) }
                             .sort_by { |i| [ i.priority == "critical" ? 0 : 1, i.id ] }

    recent_comments = Comment.joins(issue: :column)
                             .where(columns: { project_id: @project.id })
                             .includes(:user, :issue)
                             .order(created_at: :desc)
                             .limit(8)
                             .to_a

    completion_pct = issues.any? ? ((done_issues.size.to_f / issues.size) * 100).round : 0

    summary = {
      generated_at: Time.current,
      total_issues: issues.size,
      open_count: open_issues.size,
      done_count: done_issues.size,
      completion_pct: completion_pct,
      logged_hours: (total_minutes / 60.0).round(1),
      columns: columns.map { |c| { name: c.name, count: issues.count { |i| i.column_id == c.id } } },
      sprints: sprints,
      labels: labels,
      members: members,
      urgent_open: urgent_open,
      recent_comments: recent_comments
    }

    summary.merge(markdown: render_markdown(summary))
  end

  private

  def render_markdown(data)
    lines = [
      "# Project Engineering Dossier: #{@project.name}",
      "",
      "- **Team:** #{@team&.name || 'Standalone'}",
      "- **Generated:** #{data[:generated_at].strftime('%Y-%m-%d %H:%M UTC')}",
      "- **Description:** #{@project.description.presence || 'Active workspace project'}",
      "- **Completion Progress:** #{data[:completion_pct]}% (#{data[:done_count]} completed / #{data[:total_issues]} total)",
      "- **Total Logged Effort:** #{data[:logged_hours]}h",
      "",
      "## 1. Workflow Stage Architecture"
    ]

    data[:columns].each_with_index do |col, idx|
      lines << "#{idx + 1}. **#{col[:name]}** (#{col[:count]} issues)"
    end

    lines << ""
    lines << "## 2. Team Roster & Roles"
    if data[:members].any?
      data[:members].each do |tm|
        lines << "- **#{tm.user.name}** (#{tm.user.email}) [Role: #{tm.role}]"
      end
    else
      lines << "- No team members listed."
    end

    lines << ""
    lines << "## 3. Sprint Cadence"
    if data[:sprints].any?
      data[:sprints].each do |sp|
        prog = sp.progress
        lines << "- **#{sp.name}** [#{sp.status.upcase}]: #{prog[:completed_issues]}/#{prog[:total_issues]} completed#{sp.goal.present? ? " (Goal: #{sp.goal})" : ''}"
      end
    else
      lines << "- No sprints configured yet."
    end

    lines << ""
    lines << "## 4. High & Critical Open Focus Queue"
    if data[:urgent_open].any?
      data[:urgent_open].first(15).each do |issue|
        lines << "- **##{issue.id}** [#{issue.priority.to_s.upcase}] #{issue.title} (Stage: #{issue.column.name}, Owner: #{issue.assignee&.name || 'Unassigned'})"
      end
    else
      lines << "- Zero open critical or high priority issues."
    end

    lines << ""
    lines << "## 5. Label Taxonomy"
    if data[:labels].any?
      data[:labels].each do |lbl|
        lines << "- `#{lbl.name}` (#{lbl.color}): #{lbl.issues.size} tagged issues"
      end
    else
      lines << "- No labels defined yet."
    end

    lines.join("\n")
  end
end
