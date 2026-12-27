require "rails_helper"

RSpec.describe ChecklistCompletionAuditor do
  let(:owner) { User.create!(name: "CC Lead", email: "cc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "CC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "CC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "computes overall subtask completion percentage" do
    issue = todo_col.issues.create!(title: "Checklist item")
    issue.subtasks.create!(title: "Step 1", completed: true)
    issue.subtasks.create!(title: "Step 2", completed: false)

    result = described_class.new(project: project).call
    expect(result[:completion_pct]).to eq(50.0)
    expect(result[:partial_issues].size).to eq(1)
  end
end
