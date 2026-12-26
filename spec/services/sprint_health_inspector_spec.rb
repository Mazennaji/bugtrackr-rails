require "rails_helper"

RSpec.describe SprintHealthInspector do
  let(:owner) { User.create!(name: "Scrum Lead", email: "sprint-health@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Sprint Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Sprint App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let(:sprint) do
    project.sprints.create!(
      name: "Sprint 9",
      status: "active",
      starts_at: 5.days.ago,
      ends_at: 5.days.from_now
    )
  end

  it "detects mid-sprint scope creep and unowned sprint commitments" do
    planned = todo_col.issues.create!(title: "Planned item", priority: "medium", sprint: sprint, assignee: owner)
    planned.update_columns(created_at: 6.days.ago)

    late = todo_col.issues.create!(title: "Late scope creep item", priority: "critical", sprint: sprint)

    report = described_class.new(project: project, sprint: sprint).call

    expect(report[:scope_creep_issues]).to include(late)
    expect(report[:scope_creep_issues]).not_to include(planned)
    expect(report[:unowned_issues]).to include(late)
    expect(report[:signals].size).to eq(5)
  end
end
