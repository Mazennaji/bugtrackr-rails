require "rails_helper"

RSpec.describe ContributorKudosCalculator do
  let(:owner) { User.create!(name: "Kudos Lead", email: "kudos-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Kudos Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Kudos App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "ranks contributors by shipped issues and comments" do
    issue = done_col.issues.create!(title: "Shipped feature", assignee: owner)
    issue.comments.create!(user: owner, body: "Verified in staging")

    report = described_class.new(project: project).call
    expect(report[:leaderboard].first[:points]).to eq(6)
    expect(report[:markdown]).to include("Kudos Lead")
  end
end
