require "rails_helper"

RSpec.describe ReleaseGateAuditor do
  let(:owner) { User.create!(name: "Release Mgr", email: "release-gate@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Release Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Release App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "returns NO-GO when critical open issues exist and GO FOR LAUNCH when cleared" do
    crit = todo_col.issues.create!(title: "Critical migration bug", priority: "critical", assignee: owner)

    blocked_report = described_class.new(project: project).call
    expect(blocked_report[:verdict]).to eq("NO-GO")
    expect(blocked_report[:fail_count]).to be >= 1

    crit.update!(column: done_col)
    ready_report = described_class.new(project: project).call
    expect(ready_report[:verdict]).to eq("GO FOR LAUNCH")
  end
end
