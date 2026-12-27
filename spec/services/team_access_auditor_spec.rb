require "rails_helper"

RSpec.describe TeamAccessAuditor do
  let(:owner) { User.create!(name: "TA Lead", email: "ta-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "TA Team", owner: owner) }

  before { team.team_members.create!(user: owner, role: "owner") }

  it "summarizes team member roles and pending invitations" do
    team.team_invitations.create!(email: "newdev@example.com", role: "developer", invited_by: owner)

    report = described_class.new(team: team).call
    expect(report[:member_count]).to eq(1)
    expect(report[:pending_invite_count]).to eq(1)
    expect(report[:by_role]["owner"]).to eq(1)
  end
end
