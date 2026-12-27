require "rails_helper"

RSpec.describe SprintControlBoard do
  let(:owner) { User.create!(name: "SB Lead", email: "sb-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SB Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SB App") }

  it "groups project sprints by planned, active, and completed status" do
    project.sprints.create!(name: "P1", status: "planned")
    project.sprints.create!(name: "A1", status: "active")

    board = described_class.new(project: project).call
    expect(board[:planned].size).to eq(1)
    expect(board[:active].size).to eq(1)
  end
end
