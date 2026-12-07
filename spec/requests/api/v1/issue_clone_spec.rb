require "rails_helper"

RSpec.describe "Issue Cloning API", type: :request do
  let!(:dev) { User.create!(name: "Dev", email: "clone_dev@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Clone Team", owner: dev) }
  let!(:project) { Project.create!(name: "App", team: team) }
  let!(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:label) { Label.create!(name: "bug", color: "#ef4444", project: project) }
  let!(:issue) { Issue.create!(title: "Original bug", priority: "high", column: column) }

  before do
    TeamMember.create!(team: team, user: dev, role: "developer")
    IssueLabel.create!(issue: issue, label: label)
    Subtask.create!(issue: issue, title: "Reproduce", completed: true, position: 1)
  end

  it "clones an issue along with its labels and reset subtasks" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/clone",
         headers: auth_headers(dev)

    expect(response).to have_http_status(:created)
    expect(json_body["title"]).to eq("Original bug (Copy)")
    cloned = Issue.find(json_body["id"])
    expect(cloned.labels).to eq([ label ])
    expect(cloned.subtasks.first.title).to eq("Reproduce")
    expect(cloned.subtasks.first.completed).to be(false)
  end
end
