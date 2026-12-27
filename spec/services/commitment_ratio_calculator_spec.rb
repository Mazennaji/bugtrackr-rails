require "rails_helper"

RSpec.describe CommitmentRatioCalculator do
  let(:owner) { User.create!(name: "Com Lead", email: "com-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Com Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Com App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "computes commitment delivery ratio across completed sprints" do
    sprint = project.sprints.create!(name: "S1", status: "completed")
    done_col.issues.create!(title: "Shipped", sprint: sprint)
    todo_col.issues.create!(title: "Missed", sprint: sprint)

    report = described_class.new(project: project).call
    expect(report[:avg_ratio_pct]).to eq(50.0)
    expect(report[:over_committed]).to be(true)
  end
end
