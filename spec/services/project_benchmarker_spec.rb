require "rails_helper"

RSpec.describe ProjectBenchmarker do
  let(:owner) { User.create!(name: "Deming", email: "deming-bench@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Benchmark Team", owner: owner) }
  let!(:strong_proj) { team.projects.create!(name: "Alpha Platform") }
  let!(:lagging_proj) { team.projects.create!(name: "Beta Legacy") }

  before do
    a_todo = strong_proj.columns.create!(name: "To Do", position: 1)
    a_done = strong_proj.columns.create!(name: "Done", position: 2)
    a_done.issues.create!(title: "Completed item", priority: "high", assignee: owner)
    a_todo.issues.create!(title: "Owned future item", priority: "medium", assignee: owner, due_date: 5.days.from_now)

    b_todo = lagging_proj.columns.create!(name: "To Do", position: 1)
    lagging_proj.columns.create!(name: "Done", position: 2)
    b_todo.issues.create!(title: "Overdue unowned item", priority: "critical", due_date: 3.days.ago)
  end

  it "ranks team projects across 5 normalized 0..100 dimensions" do
    result = described_class.new(team: team).call

    expect(result[:project_count]).to eq(2)
    expect(result[:top_project]).to eq(strong_proj)
    expect(result[:rows].first[:rank]).to eq(1)
    expect(result[:rows].first[:composite_score]).to be > result[:rows].last[:composite_score]
  end
end
