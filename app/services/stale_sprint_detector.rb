class StaleSprintDetector
  def initialize(project:)
    @project = project
  end

  def call
    now = Time.current
    active_overdue = @project.sprints.where(status: "active").select { |s| s.ends_at.present? && s.ends_at < now }
    stale_planned = @project.sprints.where(status: "planned").where("created_at < ?", 14.days.ago).to_a

    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    rows = (active_overdue + stale_planned).uniq.map do |sprint|
      open_count = sprint.issues.where.not(column_id: done_col_id).count
      reason = sprint.status == "active" ? "Past end date (#{sprint.ends_at.to_date})" : "Planned >14 days without start"
      { sprint: sprint, open_count: open_count, reason: reason }
    end

    { rows: rows, count: rows.size }
  end
end
