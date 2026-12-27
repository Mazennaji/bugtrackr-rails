require "rails_helper"

RSpec.describe QuickPriorityEscalator do
  let(:owner) { User.create!(name: "QP Lead", email: "qp-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "QP Team", owner: owner) }
  let(:project) { team.projects.create!(name: "QP App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "identifies overdue low/medium issues and bumps priority to high" do
    issue = todo_col.issues.create!(title: "Overdue med", priority: "medium", due_date: 2.days.ago)

    escalator = described_class.new(project: project)
    expect(escalator.call[:candidate_count]).to eq(1)

    escalator.bump_to_high!(issue, actor: owner)
    expect(issue.reload.priority).to eq("high")
  end
end
