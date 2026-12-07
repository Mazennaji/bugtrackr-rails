require "rails_helper"

RSpec.describe "Api::V1::Sprints", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "sp_owner@example.com", password: "password123") }
  let!(:developer) { User.create!(name: "Dev", email: "sp_dev@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Agile", owner: owner) }
  let!(:project) { Project.create!(name: "Core", team: team) }
  let!(:done_column) { Column.create!(name: "Done", position: 1, project: project) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    TeamMember.create!(team: team, user: developer, role: "developer")
  end

  it "restricts sprint management to owner/manager and tracks sprint progress" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/sprints",
         params: { name: "Sprint 1" },
         headers: auth_headers(developer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/sprints",
         params: { name: "Sprint 1", goal: "Ship MVP" },
         headers: auth_headers(owner)
    expect(response).to have_http_status(:created)
    sprint_id = json_body["id"]

    Issue.create!(title: "Done task", column: done_column, sprint_id: sprint_id)

    patch "/api/v1/teams/#{team.id}/projects/#{project.id}/sprints/#{sprint_id}/start",
          headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
    expect(json_body["status"]).to eq("active")
    expect(json_body.dig("progress", "completed_issues")).to eq(1)

    patch "/api/v1/teams/#{team.id}/projects/#{project.id}/sprints/#{sprint_id}/complete",
          headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
    expect(json_body["status"]).to eq("completed")
  end
end
