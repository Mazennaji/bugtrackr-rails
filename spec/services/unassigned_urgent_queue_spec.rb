require "rails_helper"

RSpec.describe UnassignedUrgentQueue do
  let(:owner) { User.create!(name: "Urg Lead", email: "urg-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Urg Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Urg App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "lists unassigned critical/high issues and claims one" do
    crit = todo_col.issues.create!(title: "DB lock", priority: "critical")
    todo_col.issues.create!(title: "Assigned high", priority: "high", assignee: owner)

    queue = described_class.new(project: project)
    expect(queue.call[:total_urgent]).to eq(1)

    queue.claim!(crit, actor: owner)
    expect(crit.reload.assignee_id).to eq(owner.id)
  end
end
