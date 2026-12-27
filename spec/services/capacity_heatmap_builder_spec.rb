require "rails_helper"

RSpec.describe CapacityHeatmapBuilder do
  let(:owner) { User.create!(name: "CH Lead", email: "ch-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "CH Team", owner: owner) }
  let(:project) { team.projects.create!(name: "CH App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  before { team.team_members.create!(user: owner, role: "owner") }

  it "breaks down assigned open issues by priority per member" do
    todo_col.issues.create!(title: "Crit", priority: "critical", assignee: owner)
    todo_col.issues.create!(title: "Med", priority: "medium", assignee: owner)

    report = described_class.new(project: project, team: team).call
    row = report[:rows].first
    expect(row[:critical]).to eq(1)
    expect(row[:medium]).to eq(1)
    expect(row[:total]).to eq(2)
  end
end
