require "rails_helper"

RSpec.describe DeploymentWindowGuard do
  let(:owner) { User.create!(name: "Dep Lead", email: "dep-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Dep Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Dep App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "returns red signal when a critical issue is open" do
    todo_col.issues.create!(title: "Prod 500 error", priority: "critical")

    report = described_class.new(project: project).call
    expect(report[:signal]).to eq(:red)
    expect(report[:safe_to_deploy]).to be(false)
  end
end
