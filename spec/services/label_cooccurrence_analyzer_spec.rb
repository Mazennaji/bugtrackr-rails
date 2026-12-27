require "rails_helper"

RSpec.describe LabelCooccurrenceAnalyzer do
  let(:owner) { User.create!(name: "LC2 Lead", email: "lc2-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "LC2 Team", owner: owner) }
  let(:project) { team.projects.create!(name: "LC2 App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "counts label pairs co-occurring on the same issues" do
    l1 = project.labels.create!(name: "API", color: "#3b82f6")
    l2 = project.labels.create!(name: "Security", color: "#ef4444")
    issue = todo_col.issues.create!(title: "Auth endpoint")
    issue.labels << [ l1, l2 ]

    report = described_class.new(project: project).call
    expect(report[:pair_count]).to eq(1)
    expect(report[:pairs].first[:count]).to eq(1)
  end
end
