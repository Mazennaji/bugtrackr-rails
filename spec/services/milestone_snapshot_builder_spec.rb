require "rails_helper"

RSpec.describe MilestoneSnapshotBuilder do
  let(:owner) { User.create!(name: "MS Lead", email: "ms-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "MS Team", owner: owner) }
  let(:project) { team.projects.create!(name: "MS App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "builds per-sprint done, remaining, and critical counts" do
    sprint = project.sprints.create!(name: "M1", status: "active")
    done_col.issues.create!(title: "Done", sprint: sprint)
    todo_col.issues.create!(title: "Crit open", sprint: sprint, priority: "critical")

    report = described_class.new(project: project).call
    snap = report[:snapshots].first
    expect(snap[:done_count]).to eq(1)
    expect(snap[:remaining_count]).to eq(1)
    expect(snap[:critical_open]).to eq(1)
  end
end
