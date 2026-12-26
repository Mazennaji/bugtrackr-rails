require "rails_helper"

RSpec.describe OkrProgressTracker do
  let(:owner) { User.create!(name: "Andy Grove", email: "okr-grove@example.com", password: "password123") }
  let(:team) { Team.create!(name: "OKR Team", owner: owner) }
  let(:project) { team.projects.create!(name: "OKR App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let!(:sprint) { project.sprints.create!(name: "Q4 Reliability", goal: "Zero downtime deploys", status: "active") }
  let!(:label) { project.labels.create!(name: "Platform", color: "#3b82f6") }

  it "computes key-result completion bars and confidence statuses across sprints and labels" do
    done_issue = done_col.issues.create!(title: "Automate health probes", priority: "high", sprint: sprint)
    done_issue.labels << label
    todo_col.issues.create!(title: "Add canary alerts", priority: "medium", sprint: sprint)

    report = described_class.new(project: project).call

    expect(report[:objective_count]).to eq(2)
    expect(report[:milestone_objectives].first[:progress_pct]).to eq(50)
    expect(report[:workstream_objectives].first[:progress_pct]).to eq(100)
  end
end
