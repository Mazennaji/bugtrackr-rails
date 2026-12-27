require "rails_helper"

RSpec.describe OnboardingReadinessChecker do
  let(:owner) { User.create!(name: "Founder", email: "onboard-owner@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Onboard Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Onboard App") }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    project.columns.create!(name: "To Do", position: 1)
    project.columns.create!(name: "In Progress", position: 2)
    project.columns.create!(name: "Done", position: 3)
  end

  it "scores 8 onboarding milestones and reports completion percentage" do
    report = described_class.new(team: team, project: project, user: owner).call

    expect(report[:total_count]).to eq(8)
    expect(report[:completed_count]).to eq(2)
    expect(report[:progress_pct]).to eq(25)
  end
end
