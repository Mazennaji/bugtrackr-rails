require "rails_helper"

RSpec.describe TimeBudgetAnalyzer do
  let(:owner) { User.create!(name: "Taylor", email: "taylor-budget@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Budget Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Budget App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "flags over-budget issues and calculates variance hours accurately" do
    over = todo_col.issues.create!(title: "Overrun low task", priority: "low", assignee: owner)
    over.worklogs.create!(user: owner, minutes: 180, logged_at: Time.current)

    within = todo_col.issues.create!(title: "On-budget high task", priority: "high", assignee: owner)
    within.worklogs.create!(user: owner, minutes: 120, logged_at: Time.current)

    report = described_class.new(project: project, multiplier: 1.0).call

    expect(report[:total_budget_hours]).to eq(6.5)
    expect(report[:total_actual_hours]).to eq(5.0)
    expect(report[:over_budget_count]).to eq(1)
    expect(report[:issue_rows].first[:issue]).to eq(over)
  end
end
