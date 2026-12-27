require "rails_helper"

RSpec.describe TeamCapacityPlanner do
  let(:owner) { User.create!(name: "Cap Lead", email: "cap-lead@example.com", password: "password123") }
  let(:dev) { User.create!(name: "Cap Dev", email: "cap-dev@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Cap Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Cap App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  before do
    team.team_members.create!(user: dev, role: "developer")
  end

  it "computes member capacity utilization and historical sprint velocity" do
    sprint = project.sprints.create!(name: "Sprint 1", status: "completed")
    done_col.issues.create!(title: "Shipped A", sprint: sprint, assignee: dev)
    done_col.issues.create!(title: "Shipped B", sprint: sprint, assignee: dev)

    3.times { |i| todo_col.issues.create!(title: "Open #{i}", priority: "high", assignee: dev) }
    todo_col.issues.create!(title: "Unassigned task", priority: "low")

    report = described_class.new(project: project, team: team, wip_limit: 2).call

    expect(report[:avg_velocity]).to eq(2.0)
    expect(report[:total_open]).to eq(4)
    expect(report[:unassigned_count]).to eq(1)
    dev_load = report[:member_loads].find { |m| m[:user].id == dev.id }
    expect(dev_load[:capacity_status]).to eq(:overloaded)
    expect(dev_load[:open_count]).to eq(3)
  end
end
