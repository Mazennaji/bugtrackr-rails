require "rails_helper"

RSpec.describe CommentDensityAnalyzer do
  let(:owner) { User.create!(name: "CD Lead", email: "cd-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "CD Team", owner: owner) }
  let(:project) { team.projects.create!(name: "CD App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "computes average comments and flags silent high/critical issues" do
    silent = todo_col.issues.create!(title: "Silent critical", priority: "critical")
    discussed = todo_col.issues.create!(title: "Discussed low", priority: "low")
    discussed.comments.create!(user: owner, body: "Checking in")

    result = described_class.new(project: project).call
    expect(result[:avg_comments]).to eq(0.5)
    expect(result[:silent_urgent]).to include(silent)
  end
end
