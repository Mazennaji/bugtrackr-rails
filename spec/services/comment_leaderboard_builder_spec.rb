require "rails_helper"

RSpec.describe CommentLeaderboardBuilder do
  let(:owner) { User.create!(name: "CL Lead", email: "cl-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "CL Team", owner: owner) }
  let(:project) { team.projects.create!(name: "CL App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "ranks contributors by comment count" do
    issue = todo_col.issues.create!(title: "Discussion")
    2.times { |i| issue.comments.create!(user: owner, body: "Note #{i}") }

    report = described_class.new(project: project).call
    expect(report[:total_comments]).to eq(2)
    expect(report[:leaders].first[:comment_count]).to eq(2)
  end
end
