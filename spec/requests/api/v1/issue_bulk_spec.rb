require "rails_helper"

RSpec.describe "Bulk Issue Actions API", type: :request do
  let!(:dev) { User.create!(name: "Dev", email: "bulk_dev@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Bulk Team", owner: dev) }
  let!(:project) { Project.create!(name: "App", team: team) }
  let!(:todo) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:done) { Column.create!(name: "Done", position: 2, project: project) }
  let!(:issue1) { Issue.create!(title: "Task 1", priority: "low", column: todo) }
  let!(:issue2) { Issue.create!(title: "Task 2", priority: "low", column: todo) }

  before do
    TeamMember.create!(team: team, user: dev, role: "developer")
  end

  it "updates priority and column for multiple issues in one request" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/bulk",
         params: { issue_ids: [ issue1.id, issue2.id ], column_id: done.id, priority: "high" },
         headers: auth_headers(dev)

    expect(response).to have_http_status(:ok)
    expect(json_body["updated_count"]).to eq(2)
    expect(issue1.reload.column_id).to eq(done.id)
    expect(issue2.reload.priority).to eq("high")
  end
end
