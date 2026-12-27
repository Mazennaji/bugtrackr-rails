require "rails_helper"

RSpec.describe CarryoverTrendCalculator do
  let(:owner) { User.create!(name: "CT Lead", email: "ct-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "CT Team", owner: owner) }
  let(:project) { team.projects.create!(name: "CT App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "calculates carryover percentage across sprints" do
    sprint = project.sprints.create!(name: "S1", status: "completed")
    todo_col.issues.create!(title: "Carry", sprint: sprint)
    done_col.issues.create!(title: "Done", sprint: sprint)

    report = described_class.new(project: project).call
    expect(report[:avg_carryover_pct]).to eq(50.0)
  end
end
