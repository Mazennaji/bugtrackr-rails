require "rails_helper"

RSpec.describe "Api::V1::Issues and Attachments", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "owner@example.com", password: "password123") }
  let!(:developer) { User.create!(name: "Dev", email: "dev@example.com", password: "password123") }
  let!(:viewer) { User.create!(name: "Viewer", email: "viewer@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Product", owner: owner) }
  let!(:project) { Project.create!(name: "Web App", team: team) }
  let!(:todo_column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:done_column) { Column.create!(name: "Done", position: 2, project: project) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    TeamMember.create!(team: team, user: developer, role: "developer")
    TeamMember.create!(team: team, user: viewer, role: "viewer")
  end

  it "allows developer to create and move issues, forbids viewer, and restricts delete to owner/manager" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues",
         params: { title: "Viewer try", column_id: todo_column.id },
         headers: auth_headers(viewer)
    expect(response).to have_http_status(:forbidden)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues",
         params: { title: "Fix login", priority: "high", column_id: todo_column.id },
         headers: auth_headers(developer)
    expect(response).to have_http_status(:created)
    issue_id = json_body["id"]

    patch "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_id}/move",
          params: { column_id: done_column.id },
          headers: auth_headers(developer)
    expect(response).to have_http_status(:ok)
    expect(json_body["column_id"]).to eq(done_column.id)

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_id}",
           headers: auth_headers(developer)
    expect(response).to have_http_status(:forbidden)

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue_id}",
           headers: auth_headers(owner)
    expect(response).to have_http_status(:ok)
  end

  it "uploads, lists, and deletes file attachments on an issue" do
    issue = Issue.create!(title: "Screenshot bug", column: todo_column)
    file = Rack::Test::UploadedFile.new(
      StringIO.new("hello bugtrackr"),
      "text/plain",
      original_filename: "logs.txt"
    )

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/attachments",
         params: { file: file },
         headers: auth_headers(developer)
    expect(response).to have_http_status(:created)
    attachment_id = json_body.first["id"]
    expect(json_body.first["filename"]).to eq("logs.txt")

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/attachments",
        headers: auth_headers(viewer)
    expect(response).to have_http_status(:ok)
    expect(json_body.length).to eq(1)

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/attachments/#{attachment_id}",
           headers: auth_headers(developer)
    expect(response).to have_http_status(:ok)
    expect(issue.reload.attachments).to be_empty
  end
end
