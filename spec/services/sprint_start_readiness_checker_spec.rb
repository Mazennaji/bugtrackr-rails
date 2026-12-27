require "rails_helper"

RSpec.describe SprintStartReadinessChecker do
  let(:owner) { User.create!(name: "SR Lead", email: "sr-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SR Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SR App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "marks planned sprint ready when prioritized and >=75% assigned" do
    sprint = project.sprints.create!(name: "Planned 1", status: "planned")
    todo_col.issues.create!(title: "Ready item", priority: "high", assignee: owner, sprint: sprint)

    report = described_class.new(project: project).call
    expect(report[:rows].first[:ready]).to be(true)
  end
end
