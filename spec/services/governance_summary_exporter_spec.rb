require "rails_helper"

RSpec.describe GovernanceSummaryExporter do
  let(:owner) { User.create!(name: "GS Lead", email: "gs-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "GS Team", owner: owner) }
  let(:project) { team.projects.create!(name: "GS App") }

  it "compiles governance summary metrics into markdown" do
    pack = described_class.new(project: project).call
    expect(pack[:markdown]).to include("Governance Summary: GS App")
  end
end
