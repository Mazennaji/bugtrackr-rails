require "rails_helper"

RSpec.describe UnassignedBalancedAssigner do
  let(:owner) { User.create!(name: "UB Lead", email: "ub-lead@example.com", password: "password123") }
  let(:dev) { User.create!(name: "UB Dev", email: "ub-dev@example.com", password: "password123") }
  let(:team) { Team.create!(name: "UB Team", owner: owner) }
  let(:project) { team.projects.create!(name: "UB App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  before do
    team.team_members.create!(user: owner, role: "owner")
    team.team_members.create!(user: dev, role: "developer")
  end

  it "assigns unassigned issues to the least-loaded member" do
    todo_col.issues.create!(title: "Owner task", assignee: owner)
    unassigned = todo_col.issues.create!(title: "Needs owner")

    assigner = described_class.new(project: project, team: team)
    count = assigner.auto_assign!(limit: 1, actor: owner)

    expect(count).to eq(1)
    expect(unassigned.reload.assignee).to eq(dev)
  end
end
