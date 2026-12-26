require "rails_helper"

RSpec.describe BatchGridUpdater do
  let(:owner) { User.create!(name: "Grid Editor", email: "grid-edit@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Grid Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Grid App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  before { TeamMember.create!(team: team, user: owner, role: "owner") }

  it "updates only modified rows and leaves untouched rows unchanged" do
    changed = todo_col.issues.create!(title: "Old title", priority: "low")
    untouched = todo_col.issues.create!(title: "Stable title", priority: "medium", assignee: owner)

    result = described_class.new(
      project: project,
      team: team,
      actor: owner,
      rows_params: {
        changed.id.to_s => { title: "Updated title", column_id: done_col.id, priority: "critical", assignee_id: owner.id },
        untouched.id.to_s => { title: "Stable title", column_id: todo_col.id, priority: "medium", assignee_id: owner.id }
      }
    ).call

    expect(result[:updated_count]).to eq(1)
    expect(result[:unchanged_count]).to eq(1)
    expect(changed.reload.title).to eq("Updated title")
    expect(changed.column).to eq(done_col)
    expect(changed.priority).to eq("critical")
  end
end
