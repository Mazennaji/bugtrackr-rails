require "rails_helper"

RSpec.describe EmptyChecklistAuditor do
  let(:owner) { User.create!(name: "EC Lead", email: "ec-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "EC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "EC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "detects open high/critical issues without subtasks" do
    todo_col.issues.create!(title: "Critical no steps", priority: "critical")

    report = described_class.new(project: project).call
    expect(report[:empty_count]).to eq(1)
  end
end
