require "rails_helper"

RSpec.describe MilestoneSummaryBuilder do
  let(:owner) { User.create!(name: "Mil Lead", email: "mil-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Mil Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Mil App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "builds completion percentages for project sprints" do
    sprint = project.sprints.create!(name: "Release 1", status: "active")
    done_col.issues.create!(title: "Done task", sprint: sprint)
    todo_col.issues.create!(title: "Open task", sprint: sprint)

    report = described_class.new(project: project).call
    expect(report[:total_sprints]).to eq(1)
    expect(report[:rows].first[:completion_pct]).to eq(50.0)
  end
end
