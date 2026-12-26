require "rails_helper"

RSpec.describe WorkspaceCleanupAssistant do
  let(:owner) { User.create!(name: "Cleaner", email: "cleanup-owner@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Clean Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Clean App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "identifies and removes unused labels and empty completed sprints safely" do
    used = project.labels.create!(name: "ActiveLabel", color: "#22c55e")
    unused = project.labels.create!(name: "OrphanLabel", color: "#64748b")
    issue = todo_col.issues.create!(title: "Active issue", priority: "medium")
    issue.labels << used

    empty_sprint = project.sprints.create!(name: "Old Empty Sprint", status: "completed")

    assistant = described_class.new(project: project, team: team, user: owner)
    audit = assistant.call
    expect(audit[:total_reclaimable]).to be >= 2

    expect(assistant.execute!("unused_labels")).to eq(1)
    expect(assistant.execute!("empty_completed_sprints")).to eq(1)
    expect(Label.exists?(unused.id)).to be(false)
    expect(Label.exists?(used.id)).to be(true)
    expect(Sprint.exists?(empty_sprint.id)).to be(false)
  end
end
