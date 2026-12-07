require "rails_helper"

RSpec.describe "Api::V1::Activities", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "act_owner@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Activity Team", owner: owner) }
  let!(:project) { Project.create!(name: "Board", team: team) }
  let!(:todo) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:done) { Column.create!(name: "Done", position: 2, project: project) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
  end

  it "records and returns activities when issues are created, moved, and commented on" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues",
         params: { title: "Track history", column_id: todo.id },
         headers: auth_headers(owner)
    issue_id = json_body["id"]

    patch "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_id}/move",
          params: { column_id: done.id },
          headers: auth_headers(owner)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_id}/comments",
         params: { body: "Looks good!" },
         headers: auth_headers(owner)

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_id}/activities",
        headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
    expect(json_body.map { |a| a["action"] }).to include("created", "moved", "commented")
  end
end
