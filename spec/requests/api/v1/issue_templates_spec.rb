require "rails_helper"

RSpec.describe "Api::V1::IssueTemplates", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "tpl_owner@example.com", password: "password123") }
  let!(:dev) { User.create!(name: "Dev", email: "tpl_dev@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Tpl Team", owner: owner) }
  let!(:project) { Project.create!(name: "App", team: team) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    TeamMember.create!(team: team, user: dev, role: "developer")
  end

  it "restricts template creation to owner/manager and lets all members list templates" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issue_templates",
         params: { name: "Bug Report", title_prefix: "[BUG] ", default_priority: "high" },
         headers: auth_headers(dev)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issue_templates",
         params: { name: "Bug Report", title_prefix: "[BUG] ", description_template: "## Steps\n1.", default_priority: "high" },
         headers: auth_headers(owner)
    expect(response).to have_http_status(:created)

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/issue_templates",
        headers: auth_headers(dev)
    expect(response).to have_http_status(:ok)
    expect(json_body.first["name"]).to eq("Bug Report")
  end
end
