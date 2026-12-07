require "rails_helper"

RSpec.describe "Api::V1::Teams RBAC", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "owner@example.com", password: "password123") }
  let!(:manager) { User.create!(name: "Manager", email: "manager@example.com", password: "password123") }
  let!(:developer) { User.create!(name: "Dev", email: "dev@example.com", password: "password123") }
  let!(:viewer) { User.create!(name: "Viewer", email: "viewer@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Engineering", owner: owner) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    TeamMember.create!(team: team, user: manager, role: "manager")
    TeamMember.create!(team: team, user: developer, role: "developer")
    TeamMember.create!(team: team, user: viewer, role: "viewer")
  end

  it "allows only owner to update or delete the team" do
    patch "/api/v1/teams/#{team.id}", params: { name: "New Name" }, headers: auth_headers(manager)
    expect(response).to have_http_status(:forbidden)

    patch "/api/v1/teams/#{team.id}", params: { name: "New Name" }, headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
    expect(json_body["name"]).to eq("New Name")
  end

  it "allows manager to create projects but forbids developer and viewer" do
    post "/api/v1/teams/#{team.id}/projects", params: { name: "API" }, headers: auth_headers(developer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects", params: { name: "API" }, headers: auth_headers(viewer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects", params: { name: "API" }, headers: auth_headers(manager)
    expect(response).to have_http_status(:created)
  end

  it "prevents removing the team owner" do
    owner_membership = team.team_members.find_by!(user: owner)
    delete "/api/v1/teams/#{team.id}/team_members/#{owner_membership.id}", headers: auth_headers(owner)
    expect(response).to have_http_status(:forbidden)
  end
end
