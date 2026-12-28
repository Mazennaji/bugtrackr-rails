require "rails_helper"

RSpec.describe IssueGitHelper do
  let(:owner) { User.create!(name: "IG Lead", email: "ig-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "IG Team", owner: owner) }
  let(:project) { team.projects.create!(name: "IG App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "generates a conventional branch name and commit message" do
    issue = todo_col.issues.create!(title: "Fix OAuth callback timeout", priority: "high")
    result = described_class.new(issue: issue).call
    expect(result[:branch]).to start_with("fix/#{issue.id}-")
    expect(result[:commit_msg]).to eq("fix(##{issue.id}): Fix OAuth callback timeout")
  end
end
