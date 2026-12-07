require "rails_helper"

RSpec.describe "Api::V1::Subtasks", type: :request do
  let!(:dev) { User.create!(name: "Dev", email: "sub_dev@example.com", password: "password123") }
  let!(:viewer) { User.create!(name: "Viewer", email: "sub_view@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Sub Team", owner: dev) }
  let!(:project) { Project.create!(name: "App", team: team) }
  let!(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:issue) { Issue.create!(title: "Ship release", column: column) }

  before do
    TeamMember.create!(team: team, user: dev, role: "developer")
    TeamMember.create!(team: team, user: viewer, role: "viewer")
  end

  it "creates, toggles, and tracks completion percentage for subtasks" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/subtasks",
         params: { title: "Write tests" },
         headers: auth_headers(viewer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/subtasks",
         params: { title: "Write tests" },
         headers: auth_headers(dev)
    expect(response).to have_http_status(:created)
    subtask_id = json_body["id"]

    patch "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/subtasks/#{subtask_id}/toggle",
          headers: auth_headers(dev)
    expect(response).to have_http_status(:ok)
    expect(json_body["completed"]).to be(true)

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/subtasks",
        headers: auth_headers(viewer)
    expect(json_body["percent"]).to eq(100)
  end
end
