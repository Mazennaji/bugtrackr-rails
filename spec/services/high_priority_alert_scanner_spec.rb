require "rails_helper"

RSpec.describe HighPriorityAlertScanner do
  let(:owner) { User.create!(name: "HP Lead", email: "hp-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "HP Team", owner: owner) }
  let(:project) { team.projects.create!(name: "HP App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "flags high/critical issues missing an assignee or due date" do
    todo_col.issues.create!(title: "Unowned high", priority: "high")

    report = described_class.new(project: project).call
    expect(report[:flagged_count]).to eq(1)
  end
end
