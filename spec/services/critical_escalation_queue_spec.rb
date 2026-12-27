require "rails_helper"

RSpec.describe CriticalEscalationQueue do
  let(:owner) { User.create!(name: "CE Lead", email: "ce-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "CE Team", owner: owner) }
  let(:project) { team.projects.create!(name: "CE App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "finds overdue high issues and promotes them to critical" do
    issue = todo_col.issues.create!(title: "Late high", priority: "high", due_date: 1.day.ago)

    queue = described_class.new(project: project)
    expect(queue.call[:count]).to eq(1)

    queue.promote!(issue, actor: owner)
    expect(issue.reload.priority).to eq("critical")
  end
end
