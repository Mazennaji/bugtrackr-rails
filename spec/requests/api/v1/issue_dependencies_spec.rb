require "rails_helper"

RSpec.describe "Api::V1::IssueDependencies", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "dep_req@example.com", password: "password123") }
  let!(:viewer) { User.create!(name: "Viewer", email: "dep_view@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Deps", owner: owner) }
  let!(:project) { Project.create!(name: "Board", team: team) }
  let!(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:issue_a) { Issue.create!(title: "Deploy", column: column) }
  let!(:issue_b) { Issue.create!(title: "Run migrations", column: column) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    TeamMember.create!(team: team, user: viewer, role: "viewer")
  end

  it "links, lists, and unlinks issue blockers while enforcing RBAC" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_a.id}/dependencies",
         params: { blocker_id: issue_b.id },
         headers: auth_headers(viewer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_a.id}/dependencies",
         params: { blocker_id: issue_b.id },
         headers: auth_headers(owner)
    expect(response).to have_http_status(:created)

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_a.id}/dependencies",
        headers: auth_headers(viewer)
    expect(response).to have_http_status(:ok)
    expect(json_body["blocked_by"].map { |i| i["id"] }).to eq([ issue_b.id ])

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_a.id}/dependencies/#{issue_b.id}",
           headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
    expect(issue_a.reload.blockers).to be_empty
  end
end
