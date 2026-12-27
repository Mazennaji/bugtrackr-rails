require "rails_helper"

RSpec.describe BlockerAutoEscalator do
  let(:owner) { User.create!(name: "BA Lead", email: "ba-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BA Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BA App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "escalates low/medium blockers to high priority" do
    blocker = todo_col.issues.create!(title: "Low blocker", priority: "low")
    child = todo_col.issues.create!(title: "Child", priority: "high")
    IssueDependency.create!(issue: child, blocker: blocker)

    escalator = described_class.new(project: project)
    expect(escalator.call[:candidate_count]).to eq(1)

    escalator.escalate!(blocker, actor: owner)
    expect(blocker.reload.priority).to eq("high")
  end
end
