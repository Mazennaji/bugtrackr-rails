require "rails_helper"

RSpec.describe LabelContrastAuditor do
  let(:owner) { User.create!(name: "LC Lead", email: "lc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "LC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "LC App") }

  it "flags very dark or very bright label hex colors" do
    project.labels.create!(name: "Too Dark", color: "#050505")
    project.labels.create!(name: "Balanced", color: "#3b82f6")

    report = described_class.new(project: project).call
    expect(report[:total_labels]).to eq(2)
    expect(report[:flagged_count]).to eq(1)
  end
end
