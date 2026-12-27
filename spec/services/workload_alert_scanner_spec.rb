require "rails_helper"

RSpec.describe WorkloadAlertScanner do
  let(:owner) { User.create!(name: "WA Lead", email: "wa-lead@example.com", password: "password123") }
  let(:dev) { User.create!(name: "WA Dev", email: "wa-dev@example.com", password: "password123") }
  let(:team) { Team.create!(name: "WA Team", owner: owner) }
  let(:project) { team.projects.create!(name: "WA App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  before do
    team.team_members.create!(user: owner, role: "owner")
    team.team_members.create!(user: dev, role: "developer")
  end

  it "alerts when a member holds significantly more than team average" do
    4.times { |i| todo_col.issues.create!(title: "Task #{i}", assignee: owner) }

    report = described_class.new(project: project, team: team).call
    expect(report[:alert_count]).to eq(1)
  end
end
