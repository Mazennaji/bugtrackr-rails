require "rails_helper"

RSpec.describe WorkflowHygieneEngine do
  let(:owner) { User.create!(name: "Barbara", email: "barbara-hyg@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Hygiene Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Hygiene App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  before { TeamMember.create!(team: team, user: owner, role: "owner") }

  it "detects workflow rule violations and auto-remediates them" do
    urgent = todo_col.issues.create!(title: "Unowned critical bug", priority: "critical")
    shipped = done_col.issues.create!(title: "Shipped feature", priority: "medium", assignee: owner)
    subtask = shipped.subtasks.create!(title: "Verify changelog", position: 1, completed: false)

    engine = described_class.new(project: project, team: team)
    report = engine.call
    expect(report[:total_violations]).to be >= 2

    engine.auto_fix!("critical_unassigned", actor: owner)
    engine.auto_fix!("done_with_open_subtasks", actor: owner)

    expect(urgent.reload.assignee).to eq(owner)
    expect(subtask.reload.completed).to be(true)
  end
end
