require "rails_helper"

RSpec.describe WorkloadRebalancer do
  let(:busy_user) { User.create!(name: "Busy Dev", email: "busy-reb@example.com", password: "password123") }
  let(:free_user) { User.create!(name: "Free Dev", email: "free-reb@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Rebalance Team", owner: busy_user) }
  let(:project) { team.projects.create!(name: "Rebalance App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  before do
    TeamMember.create!(team: team, user: busy_user, role: "owner")
    TeamMember.create!(team: team, user: free_user, role: "developer")
    4.times { |n| todo_col.issues.create!(title: "Heavy task #{n}", priority: "high", assignee: busy_user) }
  end

  it "proposes and executes transfers that reduce weighted workload spread" do
    rebalancer = described_class.new(project: project, team: team)
    plan = rebalancer.call

    expect(plan[:transfers]).not_to be_empty
    expect(plan[:spread_after]).to be < plan[:spread_before]

    moved = rebalancer.apply_plan!(actor: busy_user)
    expect(moved).to be >= 1
    expect(todo_col.issues.where(assignee: free_user).count).to be >= 1
  end
end
