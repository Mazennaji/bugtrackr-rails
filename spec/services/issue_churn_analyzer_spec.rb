require "rails_helper"

RSpec.describe IssueChurnAnalyzer do
  let(:owner) { User.create!(name: "Ch Lead", email: "ch-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Ch Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Ch App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "identifies open issues with frequent move or assignment churn" do
    issue = todo_col.issues.create!(title: "Thrashing bug")
    4.times { issue.record_activity!(user: owner, action: "moved") }

    report = described_class.new(project: project, min_events: 4).call
    expect(report[:churning_count]).to eq(1)
  end
end
