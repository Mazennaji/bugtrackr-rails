require "rails_helper"

RSpec.describe SavedFilterAuditor do
  let(:owner) { User.create!(name: "SF Lead", email: "sf-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SF Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SF App") }

  it "counts shared and private saved filters" do
    project.saved_filters.create!(name: "My Bugs", user: owner, shared: false)
    project.saved_filters.create!(name: "Team Critical", user: owner, shared: true)

    report = described_class.new(project: project).call
    expect(report[:total_filters]).to eq(2)
    expect(report[:shared_count]).to eq(1)
    expect(report[:private_count]).to eq(1)
  end
end
