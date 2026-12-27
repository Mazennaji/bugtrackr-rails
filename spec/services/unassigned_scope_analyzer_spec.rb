require "rails_helper"

RSpec.describe UnassignedScopeAnalyzer do
  let(:owner) { User.create!(name: "US Lead", email: "us-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "US Team", owner: owner) }
  let(:project) { team.projects.create!(name: "US App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "calculates unassigned open scope percentage per sprint" do
    sprint = project.sprints.create!(name: "Sprint U", status: "active")
    todo_col.issues.create!(title: "Owned", sprint: sprint, assignee: owner)
    todo_col.issues.create!(title: "Unowned", sprint: sprint)

    report = described_class.new(project: project).call
    expect(report[:rows].first[:unassigned_pct]).to eq(50.0)
  end
end
