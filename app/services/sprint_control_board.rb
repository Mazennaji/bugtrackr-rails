class SprintControlBoard
  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.includes(:issues).order(created_at: :desc).to_a
    {
      planned: sprints.select { |s| s.status == "planned" },
      active: sprints.select { |s| s.status == "active" },
      completed: sprints.select { |s| s.status == "completed" }.first(5)
    }
  end
end
