require "rails_helper"

RSpec.describe BlockerChainDepthCalculator do
  let(:owner) { User.create!(name: "BC Lead", email: "bc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "computes maximum dependency chain depth across open issues" do
    a = todo_col.issues.create!(title: "Root")
    b = todo_col.issues.create!(title: "Mid")
    c = todo_col.issues.create!(title: "Leaf")
    IssueDependency.create!(issue: b, blocker: a)
    IssueDependency.create!(issue: c, blocker: b)

    report = described_class.new(project: project).call
    expect(report[:max_depth]).to eq(2)
  end
end
