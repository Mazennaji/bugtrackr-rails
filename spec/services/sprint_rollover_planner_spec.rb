require "rails_helper"

RSpec.describe SprintRolloverPlanner do
  let(:owner) { User.create!(name: "Roll Lead", email: "roll-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Roll Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Roll App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "rolls incomplete issues from an active sprint into a planned sprint" do
    s1 = project.sprints.create!(name: "Sprint 1", status: "active")
    s2 = project.sprints.create!(name: "Sprint 2", status: "planned")
    open_issue = todo_col.issues.create!(title: "Carryover", sprint: s1)
    done_col.issues.create!(title: "Done task", sprint: s1)

    planner = described_class.new(project: project, source_sprint: s1)
    expect(planner.call[:incomplete_count]).to eq(1)

    moved = planner.rollover!(issue_ids: [ open_issue.id ], target_sprint: s2, actor: owner)
    expect(moved).to eq(1)
    expect(open_issue.reload.sprint_id).to eq(s2.id)
  end
end
