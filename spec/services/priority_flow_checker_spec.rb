require "rails_helper"

RSpec.describe PriorityFlowChecker do
  let(:owner) { User.create!(name: "PF Lead", email: "pf-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "PF Team", owner: owner) }
  let(:project) { team.projects.create!(name: "PF App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "finds critical and high issues stalled in the first column" do
    todo_col.issues.create!(title: "Stalled crit", priority: "critical")
    todo_col.issues.create!(title: "Normal", priority: "low")

    report = described_class.new(project: project).call
    expect(report[:stalled_count]).to eq(1)
  end
end
