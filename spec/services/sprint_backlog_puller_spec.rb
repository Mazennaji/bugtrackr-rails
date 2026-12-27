require "rails_helper"

RSpec.describe SprintBacklogPuller do
  let(:owner) { User.create!(name: "SP Lead", email: "sp-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SP Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SP App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "pulls unscheduled high/critical issues into the active sprint" do
    sprint = project.sprints.create!(name: "Active S", status: "active")
    issue = todo_col.issues.create!(title: "Urgent backlog", priority: "high")

    puller = described_class.new(project: project)
    expect(puller.call[:candidate_count]).to eq(1)

    expect(puller.pull!(issue_ids: [ issue.id ], sprint: sprint, actor: owner)).to eq(1)
    expect(issue.reload.sprint_id).to eq(sprint.id)
  end
end
