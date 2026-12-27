require "rails_helper"

RSpec.describe ProjectScorecardCalculator do
  let(:owner) { User.create!(name: "Score Lead", email: "score-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Score Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Score App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "computes a weighted health scorecard and letter grade" do
    label = project.labels.create!(name: "Core", color: "#3b82f6")
    issue = todo_col.issues.create!(title: "Healthy task", description: "Clear spec", priority: "low", assignee: owner)
    issue.labels << label

    report = described_class.new(project: project).call
    expect(report[:overall_score]).to eq(100.0)
    expect(report[:grade]).to eq("A")
    expect(report[:dimensions].size).to eq(4)
  end
end
