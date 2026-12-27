class ProjectQuickDigestExporter
  def initialize(project:)
    @project = project
  end

  def call
    cols = @project.columns.order(:position).to_a
    done_col = cols.size > 1 ? cols.last : nil
    open_scope = done_col ? @project.issues.where.not(column_id: done_col.id) : @project.issues
    overdue_count = open_scope.where("due_date < ?", Date.current).count
    active_sprint = @project.sprints.where(status: "active").order(created_at: :desc).first
    recent_done = done_col ? done_col.issues.where("updated_at >= ?", 24.hours.ago).count : 0

    lines = [
      "# Daily Standup Digest: #{@project.name}",
      "Generated: #{Time.current.utc.strftime('%Y-%m-%d %H:%M UTC')}",
      "",
      "- **Open Issues**: #{open_scope.count}",
      "- **Overdue Issues**: #{overdue_count}",
      "- **Completed in Last 24h**: #{recent_done}",
      "- **Active Sprint**: #{active_sprint ? active_sprint.name : 'None'}"
    ]

    {
      markdown: lines.join("\n"),
      open_count: open_scope.count,
      overdue_count: overdue_count,
      recent_done: recent_done,
      active_sprint: active_sprint
    }
  end
end
