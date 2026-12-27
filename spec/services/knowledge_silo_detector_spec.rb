require "rails_helper"

RSpec.describe KnowledgeSiloDetector do
  let(:owner) { User.create!(name: "Silo Lead", email: "silo-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Silo Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Silo App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "flags labels concentrated on a single assignee" do
    lbl = project.labels.create!(name: "Billing", color: "#3b82f6")
    3.times do |i|
      issue = todo_col.issues.create!(title: "Billing #{i}", assignee: owner)
      issue.labels << lbl
    end

    report = described_class.new(project: project).call
    expect(report[:silo_count]).to eq(1)
    expect(report[:silos].first[:share_pct]).to eq(100.0)
  end
end
