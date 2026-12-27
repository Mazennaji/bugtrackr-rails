require "rails_helper"

RSpec.describe OrphanedSubtaskScanner do
  let(:owner) { User.create!(name: "OS Lead", email: "os-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "OS Team", owner: owner) }
  let(:project) { team.projects.create!(name: "OS App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "finds and resolves unchecked subtasks on completed issues" do
    issue = done_col.issues.create!(title: "Done with open subtasks")
    sub = issue.subtasks.create!(title: "Lingering step", completed: false)

    scanner = described_class.new(project: project)
    expect(scanner.call[:total_unchecked]).to eq(1)

    resolved = scanner.resolve_all!(actor: owner)
    expect(resolved).to eq(1)
    expect(sub.reload.completed).to be(true)
  end
end
