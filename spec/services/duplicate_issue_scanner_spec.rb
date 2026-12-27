require "rails_helper"

RSpec.describe DuplicateIssueScanner do
  let(:owner) { User.create!(name: "Dup Lead", email: "dup-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Dup Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Dup App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "detects similar open issue titles above the threshold" do
    todo_col.issues.create!(title: "Fix Safari login modal overflow")
    todo_col.issues.create!(title: "Safari login modal overflow bug")
    todo_col.issues.create!(title: "Upgrade PostgreSQL indexing")

    report = described_class.new(project: project, threshold: 0.45).call
    expect(report[:pair_count]).to eq(1)
    expect(report[:pairs].first[:similarity_pct]).to be >= 45
  end
end
