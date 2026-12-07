require "rails_helper"

RSpec.describe "Api::V1::SavedFilters", type: :request do
  let!(:alice) { User.create!(name: "Alice", email: "sf_alice@example.com", password: "password123") }
  let!(:bob) { User.create!(name: "Bob", email: "sf_bob@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Filter Team", owner: alice) }
  let!(:project) { Project.create!(name: "App", team: team) }

  before do
    TeamMember.create!(team: team, user: alice, role: "owner")
    TeamMember.create!(team: team, user: bob, role: "developer")
  end

  it "creates private and shared filters and scopes visibility properly" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/saved_filters",
         params: { name: "My Secret Filter", query_params: { priority_eq: "critical" }, shared: false },
         headers: auth_headers(alice)
    expect(response).to have_http_status(:created)

    post "/api/v1/teams/#{team.id}/projects/#{project.id}/saved_filters",
         params: { name: "Team Critical", query_params: { priority_eq: "critical" }, shared: true },
         headers: auth_headers(alice)
    expect(response).to have_http_status(:created)

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/saved_filters",
        headers: auth_headers(bob)
    expect(json_body.map { |f| f["name"] }).to eq([ "Team Critical" ])
  end
end
