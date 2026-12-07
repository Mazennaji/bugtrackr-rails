require "rails_helper"

RSpec.describe "Project Analytics and Export API", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "an_owner@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Metrics Team", owner: owner) }
  let!(:project) { Project.create!(name: "Core", team: team) }
  let!(:todo) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:issue) do
    Issue.create!(
      title: "Fix export",
      priority: "critical",
      column: todo,
      assignee: owner,
      due_date: 2.days.ago
    )
  end

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    Worklog.create!(issue: issue, user: owner, minutes: 45, note: "Debugging")
  end

  it "returns project analytics summary" do
    get "/api/v1/teams/#{team.id}/projects/#{project.id}/analytics", headers: auth_headers(owner)

    expect(response).to have_http_status(:ok)
    expect(json_body["total_issues"]).to eq(1)
    expect(json_body["overdue_issues"]).to eq(1)
    expect(json_body["total_logged_minutes"]).to eq(45)
    expect(json_body.dig("by_priority", "critical")).to eq(1)
  end

  it "exports project issues as JSON and CSV" do
    get "/api/v1/teams/#{team.id}/projects/#{project.id}/export", headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
    expect(json_body.first["title"]).to eq("Fix export")

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/export?export_format=csv", headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")
    expect(response.body).to include("Fix export")
  end
end
