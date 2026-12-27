require "rails_helper"

RSpec.describe WorkspaceConfigChecker do
  let(:owner) { User.create!(name: "WC Lead", email: "wc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "WC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "WC App") }

  it "scores project configuration completeness across 5 checks" do
    3.times { |i| project.columns.create!(name: "Col #{i}", position: i + 1) }
    3.times { |i| project.labels.create!(name: "Lbl #{i}", color: "#3b82f6") }
    project.issue_templates.create!(name: "Bug")
    project.sprints.create!(name: "S1", status: "active")
    project.webhooks.create!(url: "https://hooks.example.com/1", active: true)

    report = described_class.new(project: project).call
    expect(report[:score_pct]).to eq(100)
  end
end
