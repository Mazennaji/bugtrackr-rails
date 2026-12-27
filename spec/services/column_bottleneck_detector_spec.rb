require "rails_helper"

RSpec.describe ColumnBottleneckDetector do
  let(:owner) { User.create!(name: "CB Lead", email: "cb-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "CB Team", owner: owner) }
  let(:project) { team.projects.create!(name: "CB App") }
  let!(:todo_col) { project.columns.create!(name: "In Progress", position: 1) }

  it "flags columns exceeding the WIP threshold" do
    3.times { |i| todo_col.issues.create!(title: "Task #{i}") }

    report = described_class.new(project: project, wip_threshold: 2).call
    expect(report[:bottleneck_count]).to eq(1)
    expect(report[:rows].first[:over_wip]).to be(true)
  end
end
