require "rails_helper"

RSpec.describe ScopeStabilityScorer do
  let(:owner) { User.create!(name: "SS Lead", email: "ss-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SS Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SS App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "scores sprint stability based on mid-sprint scope creep" do
    sprint = project.sprints.create!(name: "S1", status: "active", starts_at: 4.days.ago)
    todo_col.issues.create!(title: "Planned", sprint: sprint, created_at: 4.days.ago)

    report = described_class.new(project: project).call
    expect(report[:avg_stability_score]).to eq(100.0)
  end
end
