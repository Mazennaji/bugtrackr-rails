require "rails_helper"

RSpec.describe SprintScopeChurnTracker do
  let(:owner) { User.create!(name: "SC2 Lead", email: "sc2-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SC2 Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SC2 App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "counts recent moved and updated activities in the active sprint" do
    sprint = project.sprints.create!(name: "Active S", status: "active")
    issue = todo_col.issues.create!(title: "Churn item", sprint: sprint)
    Activity.create!(issue: issue, user: owner, action: "moved")

    result = described_class.new(project: project).call
    expect(result[:churn_count]).to eq(1)
  end
end
