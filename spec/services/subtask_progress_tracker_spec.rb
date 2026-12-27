require "rails_helper"

RSpec.describe SubtaskProgressTracker do
  let(:owner) { User.create!(name: "Sub Lead", email: "sub-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Sub Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Sub App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "tracks subtask completion progress and near-done issues" do
    issue = todo_col.issues.create!(title: "Checklist Feature")
    issue.subtasks.create!(title: "Step 1", completed: true, position: 1)
    issue.subtasks.create!(title: "Step 2", completed: true, position: 2)
    issue.subtasks.create!(title: "Step 3", completed: true, position: 3)
    issue.subtasks.create!(title: "Step 4", completed: true, position: 4)
    issue.subtasks.create!(title: "Step 5", completed: false, position: 5)

    report = described_class.new(project: project).call
    expect(report[:tracked_count]).to eq(1)
    expect(report[:near_done_count]).to eq(1)
    expect(report[:entries].first[:progress_pct]).to eq(80.0)
  end
end
