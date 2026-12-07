require "rails_helper"

RSpec.describe Sprint, type: :model do
  let(:owner) { User.create!(name: "Owner", email: "sprint_owner@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Sprint Team", owner: owner) }
  let(:project) { Project.create!(name: "Tracker", team: team) }

  it "validates end date is after start date" do
    sprint = described_class.new(
      name: "Sprint 1",
      project: project,
      starts_at: Time.current,
      ends_at: 1.day.ago
    )
    expect(sprint).not_to be_valid
    expect(sprint.errors[:ends_at]).to include("must be after starts_at")
  end

  it "transitions status via start! and complete!" do
    sprint = described_class.create!(name: "Sprint 1", project: project)
    expect(sprint.status).to eq("planned")

    sprint.start!
    expect(sprint.status).to eq("active")

    sprint.complete!
    expect(sprint.status).to eq("completed")
  end
end
