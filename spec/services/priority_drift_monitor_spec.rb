require "rails_helper"

RSpec.describe PriorityDriftMonitor do
  let(:owner) { User.create!(name: "PD Lead", email: "pd-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "PD Team", owner: owner) }
  let(:project) { team.projects.create!(name: "PD App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "tracks recent priority change events and flags thrashing issues" do
    issue = todo_col.issues.create!(title: "Thrashing issue", priority: "high")
    Activity.create!(issue: issue, user: owner, action: "updated", metadata: { field: "priority", to: "high" })
    Activity.create!(issue: issue, user: owner, action: "updated", metadata: { field: "priority", to: "medium" })

    result = described_class.new(project: project).call
    expect(result[:total_events]).to eq(2)
    expect(result[:thrashing_issue_ids]).to include(issue.id)
  end
end
