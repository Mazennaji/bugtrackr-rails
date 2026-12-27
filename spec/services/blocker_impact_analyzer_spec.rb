require "rails_helper"

RSpec.describe BlockerImpactAnalyzer do
  let(:owner) { User.create!(name: "Blk Lead", email: "blk-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Blk Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Blk App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "identifies super blockers and downstream blocked issues" do
    root = todo_col.issues.create!(title: "DB Schema Migration", priority: "high")
    child1 = todo_col.issues.create!(title: "API Endpoint", priority: "medium")
    child2 = todo_col.issues.create!(title: "UI Form", priority: "medium")
    IssueDependency.create!(issue: child1, blocker: root)
    IssueDependency.create!(issue: child2, blocker: root)

    report = described_class.new(project: project).call

    expect(report[:blocked_count]).to eq(2)
    expect(report[:super_blockers].first[:issue].id).to eq(root.id)
    expect(report[:super_blockers].first[:downstream_count]).to eq(2)
  end
end
