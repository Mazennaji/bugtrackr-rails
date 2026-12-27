require "rails_helper"

RSpec.describe QuickIssueCloner do
  let(:owner) { User.create!(name: "QC Lead", email: "qc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "QC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "QC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "clones an issue along with its labels and subtasks" do
    lbl = project.labels.create!(name: "API", color: "#3b82f6")
    source = todo_col.issues.create!(title: "Auth Flow", priority: "high")
    source.labels << lbl
    source.subtasks.create!(title: "Write spec", completed: true, position: 1)

    copy = described_class.new(project: project).clone!(source, actor: owner)
    expect(copy.title).to eq("[Copy] Auth Flow")
    expect(copy.labels).to include(lbl)
    expect(copy.subtasks.first.completed).to be(false)
  end
end
