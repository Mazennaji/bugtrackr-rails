require "rails_helper"

RSpec.describe MentionTrackerService do
  let(:owner) { User.create!(name: "MT Lead", email: "mt-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "MT Team", owner: owner) }
  let(:project) { team.projects.create!(name: "MT App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "extracts @mentions from recent open issue comments" do
    issue = todo_col.issues.create!(title: "Need review")
    issue.comments.create!(user: owner, body: "Hey @alex please check this.")

    report = described_class.new(project: project).call
    expect(report[:mention_count]).to eq(1)
    expect(report[:mentions].first[:handles]).to eq([ "alex" ])
  end
end
