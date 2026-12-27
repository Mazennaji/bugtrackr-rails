class ProjectJsonBackupExporter
  def initialize(project:)
    @project = project
  end

  def call
    payload = {
      exported_at: Time.current.utc.iso8601,
      project: {
        id: @project.id,
        name: @project.name,
        description: @project.description
      },
      columns: @project.columns.order(:position).map { |c| { id: c.id, name: c.name, position: c.position } },
      sprints: @project.sprints.order(:created_at).map { |s| { id: s.id, name: s.name, status: s.status } },
      labels: @project.labels.order(:name).map { |l| { name: l.name, color: l.color } },
      issues: @project.issues.includes(:subtasks, :labels).map do |i|
        {
          id: i.id,
          title: i.title,
          description: i.description,
          priority: i.priority,
          column_id: i.column_id,
          sprint_id: i.sprint_id,
          due_date: i.due_date&.iso8601,
          labels: i.labels.map(&:name),
          subtasks: i.subtasks.map { |st| { title: st.title, completed: st.completed } }
        }
      end
    }

    {
      issue_count: payload[:issues].size,
      json: JSON.pretty_generate(payload)
    }
  end
end
