require "rails_helper"

RSpec.describe "Api::V1::Labels", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "owner@example.com", password: "password123") }
  let!(:developer) { User.create!(name: "Dev", email: "dev@example.com", password: "password123") }
  let!(:viewer) { User.create!(name: "Viewer", email: "viewer@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Core", owner: owner) }
  let!(:project) { Project.create!(name: "App", team: team) }
  let!(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:issue) { Issue.create!(title: "Slow query", column: column) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    TeamMember.create!(team: team, user: developer, role: "developer")
    TeamMember.create!(team: team, user: viewer, role: "viewer")
  end

  it "restricts label creation to owner/manager and allows developer to tag/untag issues" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/labels",
         params: { name: "bug", color: "#ef4444" },
         headers: auth_headers(developer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/labels",
         params: { name: "bug", color: "#ef4444" },
         headers: auth_headers(owner)
    expect(response).to have_http_status(:created)
    label_id = json_body["id"]

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/labels",
         params: { label_id: label_id },
         headers: auth_headers(viewer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/labels",
         params: { label_id: label_id },
         headers: auth_headers(developer)
    expect(response).to have_http_status(:created)
    expect(json_body.map { |l| l["name"] }).to eq([ "bug" ])

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/labels/#{label_id}",
           headers: auth_headers(developer)
    expect(response).to have_http_status(:ok)
    expect(issue.reload.labels).to be_empty
  end
end
