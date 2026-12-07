require "rails_helper"

RSpec.describe "Api::V1::Watchers", type: :request do
  let!(:user) { User.create!(name: "Watcher", email: "watch@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Watch Team", owner: user) }
  let!(:project) { Project.create!(name: "Board", team: team) }
  let!(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:issue) { Issue.create!(title: "Watch me", column: column) }

  before do
    TeamMember.create!(team: team, user: user, role: "viewer")
  end

  it "allows a team member to watch, list watchers, and unwatch an issue" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/watchers",
         headers: auth_headers(user)
    expect(response).to have_http_status(:created)

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/watchers",
        headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(json_body.map { |u| u["id"] }).to eq([ user.id ])

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/watchers",
           headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(issue.reload.watchers).to be_empty
  end
end
