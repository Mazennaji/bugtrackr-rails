require "rails_helper"

RSpec.describe "Api::V1::Bookmarks", type: :request do
  let!(:user) { User.create!(name: "Alice", email: "bm_alice@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "BM Team", owner: user) }
  let!(:project) { Project.create!(name: "App", team: team) }
  let!(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:issue) { Issue.create!(title: "Important task", priority: "high", column: column) }

  before do
    TeamMember.create!(team: team, user: user, role: "developer")
  end

  it "bookmarks, lists, and removes an issue bookmark" do
    post "/api/v1/bookmarks", params: { issue_id: issue.id }, headers: auth_headers(user)
    expect(response).to have_http_status(:created)

    get "/api/v1/bookmarks", headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(json_body.map { |b| b["issue_id"] }).to eq([ issue.id ])

    delete "/api/v1/bookmarks/#{issue.id}", headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(user.reload.bookmarks).to be_empty
  end
end
