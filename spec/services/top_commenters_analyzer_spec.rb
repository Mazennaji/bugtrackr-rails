require "rails_helper"

RSpec.describe TopCommentersAnalyzer do
  let(:owner) { User.create!(name: "TC Lead", email: "tc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "TC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "TC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "ranks members by recent comment count" do
    issue = todo_col.issues.create!(title: "Chatty issue")
    issue.comments.create!(user: owner, body: "First note")
    issue.comments.create!(user: owner, body: "Second note")

    result = described_class.new(project: project).call
    expect(result[:total_comments]).to eq(2)
    expect(result[:leaders].first[:user]).to eq(owner)
  end
end
