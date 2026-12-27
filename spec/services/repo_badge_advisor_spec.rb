require "rails_helper"

RSpec.describe RepoBadgeAdvisor do
  let(:owner) { User.create!(name: "RB Lead", email: "rb-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "RB Team", owner: owner) }
  let(:project) { team.projects.create!(name: "RB App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "tracks workspace milestone achievements" do
    5.times { |i| done_col.issues.create!(title: "Issue #{i}") }
    report = described_class.new(project: project, team: team).call
    expect(report[:achieved_count]).to be >= 2
  end
end
