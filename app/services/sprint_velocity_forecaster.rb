class SprintVelocityForecaster
  def initialize(project:)
    @project = project
  end

  def call
    done_col_id = @project.columns.order(:position).last&.id
    completed_sprints = @project.sprints.where(status: "completed").order(created_at: :desc).limit(3).to_a
    velocities = completed_sprints.map do |sprint|
      done_count = done_col_id ? sprint.issues.where(column_id: done_col_id).count : 0
      { sprint: sprint, completed_count: done_count }
    end

    avg_velocity = velocities.any? ? (velocities.sum { |v| v[:completed_count] }.to_f / velocities.size).round(1) : 0.0
    active_sprint = @project.sprints.where(status: "active").order(created_at: :desc).first
    active_total = active_sprint ? active_sprint.issues.count : 0

    {
      recent_sprints: velocities,
      forecast_velocity: avg_velocity,
      active_sprint: active_sprint,
      active_scope: active_total
    }
  end
end
