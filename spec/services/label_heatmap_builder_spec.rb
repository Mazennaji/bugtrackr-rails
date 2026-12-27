require "rails_helper"

RSpec.describe LabelHeatmapBuilder do
  let(:owner) { User.create!(name: "LH Lead", email: "lh-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "LH Team", owner: owner) }
  let(:project) { team.projects.create!(name: "LH App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "breaks down open issues per label by priority" do
    lbl = project.labels.create!(name: "Infra", color: "#3b82f6")
    issue = todo_col.issues.create!(title: "Redis failover", priority: "critical")
    issue.labels << lbl

    report = described_class.new(project: project).call
    expect(report[:rows].first[:critical]).to eq(1)
  end
end
