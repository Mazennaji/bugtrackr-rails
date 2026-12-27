require "rails_helper"

RSpec.describe WorklogBurnAnalyzer do
  let(:owner) { User.create!(name: "WL Lead", email: "wl-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "WL Team", owner: owner) }
  let(:project) { team.projects.create!(name: "WL App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "aggregates logged worklog minutes and hours by user and issue" do
    issue = todo_col.issues.create!(title: "Heavy refactor")
    issue.worklogs.create!(user: owner, minutes: 90)

    report = described_class.new(project: project).call
    expect(report[:total_minutes]).to eq(90)
    expect(report[:total_hours]).to eq(1.5)
    expect(report[:by_user].first[:hours]).to eq(1.5)
  end
end
