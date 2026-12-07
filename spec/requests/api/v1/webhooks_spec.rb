require "rails_helper"

RSpec.describe "Api::V1::Webhooks", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "wh_owner@example.com", password: "password123") }
  let!(:developer) { User.create!(name: "Dev", email: "wh_dev@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Hooks Team", owner: owner) }
  let!(:project) { Project.create!(name: "App", team: team) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    TeamMember.create!(team: team, user: developer, role: "developer")
  end

  it "restricts webhook management to owner/manager and exposes secret only on creation" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/webhooks",
         params: { url: "https://example.com/hook", events: [ "issue.created" ] },
         headers: auth_headers(developer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/webhooks",
         params: { url: "https://example.com/hook", events: [ "issue.created", "issue.moved" ] },
         headers: auth_headers(owner)
    expect(response).to have_http_status(:created)
    expect(json_body["secret"]).to be_present
    webhook_id = json_body["id"]

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/webhooks",
        headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
    expect(json_body.first["secret"]).to be_nil

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/webhooks/#{webhook_id}",
           headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
  end
end
