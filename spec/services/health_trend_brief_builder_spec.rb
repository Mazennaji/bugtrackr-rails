require "rails_helper"

RSpec.describe HealthTrendBriefBuilder do
  let(:owner) { User.create!(name: "HT Lead", email: "ht-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "HT Team", owner: owner) }
  let(:project) { team.projects.create!(name: "HT App") }

  it "generates a downloadable health and trend markdown brief" do
    brief = described_class.new(project: project).call
    expect(brief[:markdown]).to include("Health & Trend Brief: HT App")
  end
end
