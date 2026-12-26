require "rails_helper"

RSpec.describe ShiftHandoffBuilder do
  let(:owner) { User.create!(name: "OnCall Eng", email: "handoff-eng@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Handoff Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Handoff App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "compiles urgent arrivals, open questions, and Markdown handoff notes" do
    urgent = todo_col.issues.create!(title: "EU queue backlog rising", priority: "critical", assignee: owner)
    urgent.comments.create!(user: owner, body: "Should we scale worker replicas to 8?")

    handoff = described_class.new(project: project, hours_window: 16).call

    expect(handoff[:new_urgent]).to include(urgent)
    expect(handoff[:open_questions].size).to eq(1)
    expect(handoff[:markdown]).to include("EU queue backlog rising")
  end
end
