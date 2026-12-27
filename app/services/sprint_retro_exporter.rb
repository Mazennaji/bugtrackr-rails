class SprintRetroExporter
  def initialize(project:)
    @project = project
  end

  def call
    sprint = @project.sprints.where(status: %w[completed active]).order(created_at: :desc).first
    return { sprint: nil, markdown: "# Sprint Retro\n\nNo active or completed sprints found." } unless sprint

    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    issues = sprint.issues.to_a
    completed = done_col_id ? issues.select { |i| i.column_id == done_col_id } : []
    carried_over = issues - completed

    lines = [
      "# Sprint Retrospective: #{sprint.name}",
      "Status: #{sprint.status}",
      "",
      "## Completed (#{completed.size})",
      *completed.map { |i| "- ##{i.id} #{i.title}" },
      "",
      "## Carried Over / Remaining (#{carried_over.size})",
      *carried_over.map { |i| "- ##{i.id} #{i.title} (#{i.priority})" }
    ]

    {
      sprint: sprint,
      completed_count: completed.size,
      carried_over_count: carried_over.size,
      markdown: lines.join("\n")
    }
  end
end
