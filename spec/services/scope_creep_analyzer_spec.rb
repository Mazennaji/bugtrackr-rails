require "rails_helper"

RSpec.describe ScopeCreepAnalyzer do
  let(:owner) { User.create!(name: "Scope Lead", email: "scope-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Scope Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Scope App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "computes mid-sprint additions and scope creep percentage" do
    sprint = project.sprints.create!(name: "Sprint X", status: "active", starts_at: 5.days.ago)
    todo_col.issues.create!(title: "Initial Task", sprint: sprint, created_at: 5.days.ago)
    todo_col.issues.create!(title: "Unplanned Task", sprint: sprint, created_at: 1.day.ago)

    report = described_class.new(project: project, sprint: sprint).call

    expect(report[:initial_count]).to eq(1)
    expect(report[:added_count]).to eq(1)
    expect(report[:scope_creep_pct]).to eq(100.0)
  end
end
