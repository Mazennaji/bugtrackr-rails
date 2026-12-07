require "rails_helper"

RSpec.describe IssueDependency, type: :model do
  let(:owner) { User.create!(name: "Owner", email: "dep_owner@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Dep Team", owner: owner) }
  let(:project) { Project.create!(name: "Tracker", team: team) }
  let(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let(:issue_a) { Issue.create!(title: "Issue A", column: column) }
  let(:issue_b) { Issue.create!(title: "Issue B", column: column) }

  it "prevents an issue from blocking itself" do
    dep = described_class.new(issue: issue_a, blocker: issue_a)
    expect(dep).not_to be_valid
    expect(dep.errors[:blocker_id]).to include("cannot be the same as the issue")
  end

  it "prevents circular dependencies" do
    described_class.create!(issue: issue_a, blocker: issue_b)
    cycle = described_class.new(issue: issue_b, blocker: issue_a)
    expect(cycle).not_to be_valid
    expect(cycle.errors[:blocker_id]).to include("would create a circular dependency")
  end
end
