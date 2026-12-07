require "rails_helper"

RSpec.describe "Api::V1::TeamInvitations", type: :request do
  let!(:owner) { User.create!(name: "Owner", email: "inv_owner@example.com", password: "password123") }
  let!(:invitee) { User.create!(name: "Invitee", email: "invitee@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Invite Team", owner: owner) }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
  end

  it "creates a team invitation token and lets the invited user accept it" do
    post "/api/v1/teams/#{team.id}/invitations",
         params: { email: "invitee@example.com", role: "developer" },
         headers: auth_headers(owner)
    expect(response).to have_http_status(:created)
    token = json_body["token"]
    expect(token).to be_present

    post "/api/v1/invitations/#{token}/accept", headers: auth_headers(invitee)
    expect(response).to have_http_status(:ok)
    expect(team.members.reload).to include(invitee)
  end
end
