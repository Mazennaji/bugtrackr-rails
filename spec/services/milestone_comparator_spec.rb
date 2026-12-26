require "rails_helper"

RSpec.describe MilestoneComparator do
  let(:owner) { User.create!(name: "Compare Lead", email: "sprint-diff@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Diff Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Diff App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let(:sprint_a) { project.sprints.create!(name: "Sprint A", status: "completed") }
  let(:sprint_b) { project.sprints.create!(name: "Sprint B", status: "active") }

  it "computes velocity, weighted effort point, and priority-mix deltas across two sprints" do
    done_col.issues.create!(title: "A1", priority: "medium", sprint: sprint_a, assignee: owner)
    done_col.issues.create!(title: "B1", priority: "critical", sprint: sprint_b, assignee: owner)
    done_col.issues.create!(title: "B2", priority: "high", sprint: sprint_b, assignee: owner)

    diff = described_class.new(project: project, sprint_a: sprint_a, sprint_b: sprint_b).call

    expect(diff[:deltas][:completed_issues]).to eq(1)
    expect(diff[:deltas][:completed_points]).to eq(6)
    expect(diff[:priority_comparison].size).to eq(4)
  end
end
