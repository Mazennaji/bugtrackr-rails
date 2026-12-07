require "rails_helper"

RSpec.describe "Api::V1::Worklogs", type: :request do
  let!(:dev) { User.create!(name: "Dev", email: "wl_dev@example.com", password: "password123") }
  let!(:viewer) { User.create!(name: "Viewer", email: "wl_view@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Time Team", owner: dev) }
  let!(:project) { Project.create!(name: "App", team: team) }
  let!(:column) { Column.create!(name: "In Progress", position: 1, project: project) }
  let!(:issue) { Issue.create!(title: "Optimize SQL", column: column) }

  before do
    TeamMember.create!(team: team, user: dev, role: "developer")
    TeamMember.create!(team: team, user: viewer, role: "viewer")
  end

  it "logs time, calculates totals, and enforces RBAC" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/worklogs",
         params: { minutes: 30, note: "Investigating" },
         headers: auth_headers(viewer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/worklogs",
         params: { minutes: 90, note: "Added composite index" },
         headers: auth_headers(dev)
    expect(response).to have_http_status(:created)
    log_id = json_body["id"]

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/worklogs",
        headers: auth_headers(viewer)
    expect(response).to have_http_status(:ok)
    expect(json_body["total_minutes"]).to eq(90)
    expect(json_body["total_hours"]).to eq(1.5)

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/worklogs/#{log_id}",
           headers: auth_headers(dev)
    expect(response).to have_http_status(:ok)
  end
end
