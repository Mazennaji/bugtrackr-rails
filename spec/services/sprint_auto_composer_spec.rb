require "rails_helper"

RSpec.describe SprintAutoComposer do
  let(:owner) { User.create!(name: "Dantzig", email: "dantzig-sprint@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Composer Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Composer App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let(:sprint) { project.sprints.create!(name: "Sprint Auto 1", status: "planned") }

  before { TeamMember.create!(team: team, user: owner, role: "owner") }

  it "selects unblocked high-density backlog items within budget and commits them to a sprint" do
    urgent = todo_col.issues.create!(title: "Critical unblocked task", priority: "critical")
    blocker = todo_col.issues.create!(title: "Upstream blocker", priority: "high")
    blocked = todo_col.issues.create!(title: "Blocked task", priority: "critical")
    blocked.issue_dependencies.create!(blocker: blocker)

    composer = described_class.new(project: project, team: team, budget_hours: 12.0)
    plan = composer.call

    selected_ids = plan[:selected].map { |r| r[:issue].id }
    expect(selected_ids).to include(urgent.id, blocker.id)
    expect(selected_ids).not_to include(blocked.id)

    committed = composer.commit!(sprint: sprint, actor: owner)
    expect(committed).to eq(2)
    expect(urgent.reload.sprint).to eq(sprint)
  end
end
