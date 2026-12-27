class QuickSprintSeeder
  def initialize(project:)
    @project = project
  end

  def call
    count = @project.sprints.count
    suggested_name = "Sprint #{count + 1}"
    unscheduled_count = @project.issues.where(sprint_id: nil).count

    {
      existing_count: count,
      suggested_name: suggested_name,
      unscheduled_count: unscheduled_count
    }
  end

  def create_and_seed!(name:, pull_limit: 5, actor:)
    sprint_name = name.to_s.strip.presence || "Sprint #{@project.sprints.count + 1}"
    sprint = @project.sprints.create!(name: sprint_name, status: "planned")
    limit = pull_limit.to_i.clamp(0, 25)
    pulled = 0

    if limit.positive?
      @project.issues.where(sprint_id: nil).by_severity.limit(limit).each do |issue|
        issue.update!(sprint: sprint)
        issue.record_activity!(user: actor, action: "updated", metadata: { seeded_into_sprint: sprint.id })
        pulled += 1
      end
    end

    { sprint: sprint, pulled_count: pulled }
  end
end
