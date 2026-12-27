require "rails_helper"

RSpec.describe LoadBalanceCalculator do
  let(:owner) { User.create!(name: "LB Lead", email: "lb-lead@example.com", password: "password123") }
  let(:dev) { User.create!(name: "LB Dev", email: "lb-dev@example.com", password: "password123") }
  let(:team) { Team.create!(name: "LB Team", owner: owner) }
  let(:project) { team.projects.create!(name: "LB App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  before { team.team_members.create!(user: dev, role: "developer") }

  it "computes workload spread and fairness score across team members" do
    todo_col.issues.create!(title: "Task 1", assignee: owner)
    todo_col.issues.create!(title: "Task 2", assignee: dev)

    report = described_class.new(project: project, team: team).call
    expect(report[:spread]).to eq(0)
    expect(report[:fairness_score]).to eq(100.0)
  end
end
