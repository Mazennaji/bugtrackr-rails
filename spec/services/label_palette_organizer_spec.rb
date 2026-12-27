require "rails_helper"

RSpec.describe LabelPaletteOrganizer do
  let(:owner) { User.create!(name: "LP Lead", email: "lp-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "LP Team", owner: owner) }
  let(:project) { team.projects.create!(name: "LP App") }

  it "organizes project labels by color and usage count" do
    project.labels.create!(name: "Bug", color: "#ef4444")

    report = described_class.new(project: project).call
    expect(report[:total_labels]).to eq(1)
  end
end
