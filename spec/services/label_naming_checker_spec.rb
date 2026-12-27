require "rails_helper"

RSpec.describe LabelNamingChecker do
  let(:owner) { User.create!(name: "LN Lead", email: "ln-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "LN Team", owner: owner) }
  let(:project) { team.projects.create!(name: "LN App") }

  it "flags labels with spaces or excessive length" do
    project.labels.create!(name: "bad label name!", color: "#3b82f6")
    project.labels.create!(name: "backend-api", color: "#22c55e")

    report = described_class.new(project: project).call
    expect(report[:flagged_count]).to eq(1)
  end
end
