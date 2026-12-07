require "rails_helper"

RSpec.describe "Api::V1::Search", type: :request do
  let!(:alice) { User.create!(name: "Alice", email: "srch_alice@example.com", password: "password123") }
  let!(:bob) { User.create!(name: "Bob", email: "srch_bob@example.com", password: "password123") }
  let!(:alice_team) { Team.create!(name: "Alpha", owner: alice) }
  let!(:bob_team) { Team.create!(name: "Beta", owner: bob) }
  let!(:alice_project) { Project.create!(name: "Billing Engine", team: alice_team) }
  let!(:bob_project) { Project.create!(name: "Billing Secret", team: bob_team) }
  let!(:alice_col) { Column.create!(name: "Todo", position: 1, project: alice_project) }
  let!(:bob_col) { Column.create!(name: "Todo", position: 1, project: bob_project) }
  let!(:alice_issue) { Issue.create!(title: "Fix billing invoice", column: alice_col) }
  let!(:bob_issue) { Issue.create!(title: "Private billing bug", column: bob_col) }

  before do
    TeamMember.create!(team: alice_team, user: alice, role: "owner")
    TeamMember.create!(team: bob_team, user: bob, role: "owner")
    Comment.create!(issue: alice_issue, user: alice, body: "Checking billing totals")
  end

  it "searches across accessible projects, issues, and comments without leaking other teams" do
    get "/api/v1/search?q=billing", headers: auth_headers(alice)

    expect(response).to have_http_status(:ok)
    expect(json_body["projects"].map { |p| p["id"] }).to eq([ alice_project.id ])
    expect(json_body["issues"].map { |i| i["id"] }).to eq([ alice_issue.id ])
    expect(json_body["comments"].length).to eq(1)
  end
end
