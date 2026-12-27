require "rails_helper"

RSpec.describe WorkloadFairnessGauge do
  let(:owner) { User.create!(name: "WF Lead", email: "wf-lead@example.com", password: "password123") }
  let(:dev) { User.create!(name: "WF Dev", email: "wf-dev@example.com", password: "password123") }
  let(:team) { Team.create!(name: "WF Team", owner: owner) }
  let(:project) { team.projects.create!(name: "WF App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  before do
    team.team_members.create!(user: owner, role: "owner")
    team.team_members.create!(user: dev, role: "developer")
  end

  it "computes min/max fairness ratio across members" do
    todo_col.issues.create!(title: "T1", assignee: owner)
    todo_col.issues.create!(title: "T2", assignee: dev)

    report = described_class.new(project: project, team: team).call
    expect(report[:fairness_pct]).to eq(100.0)
  end
end
