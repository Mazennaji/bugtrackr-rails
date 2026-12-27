require "rails_helper"

RSpec.describe SprintRetroExporter do
  let(:owner) { User.create!(name: "SR Lead", email: "sr-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SR Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SR App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "builds a markdown sprint retrospective pack" do
    sprint = project.sprints.create!(name: "Sprint 9", status: "completed")
    done_col.issues.create!(title: "Shipped", sprint: sprint)
    todo_col.issues.create!(title: "Carried", sprint: sprint, priority: "high")

    result = described_class.new(project: project).call
    expect(result[:completed_count]).to eq(1)
    expect(result[:carried_over_count]).to eq(1)
    expect(result[:markdown]).to include("# Sprint Retrospective: Sprint 9")
  end
end
