require "rails_helper"

RSpec.describe PlaybookLauncher do
  let(:owner) { User.create!(name: "Lead Eng", email: "playbook-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Playbook Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Playbook App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "creates sequential issues with subtasks and upstream-to-downstream dependency links" do
    issues = described_class.new(project: project).launch!(
      playbook_key: "performance_sprint",
      actor: owner,
      prefix: "v2.0"
    )

    expect(issues.size).to eq(3)
    expect(issues.first.title).to start_with("[v2.0] ")
    expect(issues.first.subtasks.count).to be >= 2
    expect(issues[1].blockers).to include(issues[0])
    expect(issues[2].blockers).to include(issues[1])
  end
end
