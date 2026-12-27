require "rails_helper"

RSpec.describe CarryoverRiskPredictor do
  let(:owner) { User.create!(name: "CR Lead", email: "cr-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "CR Team", owner: owner) }
  let(:project) { team.projects.create!(name: "CR App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "flags active sprint issues with carryover risk factors" do
    sprint = project.sprints.create!(name: "Active S", status: "active")
    todo_col.issues.create!(title: "Risky task", sprint: sprint, priority: "critical")

    report = described_class.new(project: project).call
    expect(report[:at_risk_count]).to eq(1)
    expect(report[:at_risk].first[:reasons]).to include("Unassigned", "Critical/High priority")
  end
end
