require "rails_helper"

RSpec.describe SprintGoalSummarizer do
  let(:owner) { User.create!(name: "SG Lead", email: "sg-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SG Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SG App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "summarizes active and planned sprints with progress and unassigned counts" do
    sprint = project.sprints.create!(name: "Sprint A", status: "active")
    done_col.issues.create!(title: "Done", sprint: sprint, assignee: owner)
    todo_col.issues.create!(title: "Open", sprint: sprint)

    report = described_class.new(project: project).call
    expect(report[:sprint_count]).to eq(1)
    expect(report[:rows].first[:progress_pct]).to eq(50.0)
    expect(report[:rows].first[:unassigned_open]).to eq(1)
  end
end
