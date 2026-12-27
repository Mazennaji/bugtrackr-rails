require "rails_helper"

RSpec.describe BlockerReportExporter do
  let(:owner) { User.create!(name: "BE Lead", email: "be-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BE Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BE App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "exports active blocking relationships into markdown" do
    root = todo_col.issues.create!(title: "Root")
    child = todo_col.issues.create!(title: "Child")
    IssueDependency.create!(issue: child, blocker: root)

    pack = described_class.new(project: project).call
    expect(pack[:blocked_count]).to eq(1)
    expect(pack[:markdown]).to include("Child")
  end
end
