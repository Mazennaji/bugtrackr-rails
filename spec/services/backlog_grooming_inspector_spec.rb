require "rails_helper"

RSpec.describe BacklogGroomingInspector do
  let(:owner) { User.create!(name: "Groom Lead", email: "groom-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Groom Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Groom App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "audits unscheduled backlog issues for completeness gaps" do
    label = project.labels.create!(name: "Backend", color: "#3b82f6")
    ready_issue = todo_col.issues.create!(title: "Ready", description: "Detailed spec", priority: "high", assignee: owner)
    ready_issue.labels << label
    todo_col.issues.create!(title: "Needs grooming")

    report = described_class.new(project: project).call

    expect(report[:total_backlog]).to eq(2)
    expect(report[:ready_count]).to eq(1)
    expect(report[:needs_grooming_count]).to eq(1)
    expect(report[:readiness_pct]).to eq(50.0)
  end
end
