require "rails_helper"

RSpec.describe OrphanedWorkFinder do
  let(:owner) { User.create!(name: "Orp Lead", email: "orp-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Orp Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Orp App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "finds completely unlinked issues and assigns them to the active sprint" do
    sprint = project.sprints.create!(name: "Active Sprint", status: "active")
    orphan = todo_col.issues.create!(title: "Orphan bug")

    finder = described_class.new(project: project)
    expect(finder.call[:orphan_count]).to eq(1)

    expect(finder.assign_to_active_sprint!(orphan, actor: owner)).to be(true)
    expect(orphan.reload.sprint_id).to eq(sprint.id)
  end
end
