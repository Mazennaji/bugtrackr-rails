require "rails_helper"

RSpec.describe ContributorMatrixBuilder do
  let(:owner) { User.create!(name: "Mat Lead", email: "mat-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Mat Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Mat App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  before { team.team_members.create!(user: owner, role: "owner") }

  it "builds a unified contributor matrix with open issues, comments, and worklogs" do
    issue = todo_col.issues.create!(title: "Matrix task", assignee: owner)
    issue.comments.create!(user: owner, body: "Working on it")
    issue.worklogs.create!(user: owner, minutes: 60)

    report = described_class.new(project: project, team: team).call
    row = report[:rows].first
    expect(row[:assigned_open]).to eq(1)
    expect(row[:comments_count]).to eq(1)
    expect(row[:worklog_hours]).to eq(1.0)
  end
end
