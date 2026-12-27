require "rails_helper"

RSpec.describe ActivityPulseSummarizer do
  let(:owner) { User.create!(name: "Act Lead", email: "act-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Act Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Act App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "summarizes project activity events by action type" do
    issue = todo_col.issues.create!(title: "Tracked issue")
    issue.record_activity!(user: owner, action: "created")
    issue.record_activity!(user: owner, action: "moved")

    report = described_class.new(project: project).call
    expect(report[:total_events]).to eq(2)
    expect(report[:by_action]["created"]).to eq(1)
  end
end
