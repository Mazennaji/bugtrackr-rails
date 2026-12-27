require "rails_helper"

RSpec.describe UnlabeledIssueSweeper do
  let(:owner) { User.create!(name: "UL Lead", email: "ul-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "UL Team", owner: owner) }
  let(:project) { team.projects.create!(name: "UL App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "finds unlabeled open issues and tags selected ones" do
    lbl = project.labels.create!(name: "Triage", color: "#3b82f6")
    issue = todo_col.issues.create!(title: "Unlabeled task")

    sweeper = described_class.new(project: project)
    expect(sweeper.call[:unlabeled_count]).to eq(1)

    expect(sweeper.tag_selected!(issue_ids: [ issue.id ], label: lbl, actor: owner)).to eq(1)
    expect(issue.labels.reload).to include(lbl)
  end
end
