require "rails_helper"

RSpec.describe IdleMemberScanner do
  let(:owner) { User.create!(name: "IM Lead", email: "im-lead@example.com", password: "password123") }
  let(:idle_dev) { User.create!(name: "Idle Dev", email: "idle-dev@example.com", password: "password123") }
  let(:team) { Team.create!(name: "IM Team", owner: owner) }
  let(:project) { team.projects.create!(name: "IM App") }

  before { team.team_members.create!(user: idle_dev, role: "developer") }

  it "identifies members with zero open issues and zero recent activity" do
    report = described_class.new(project: project, team: team).call
    expect(report[:idle_count]).to eq(1)
  end
end
