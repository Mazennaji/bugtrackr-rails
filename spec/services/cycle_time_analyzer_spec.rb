require "rails_helper"

RSpec.describe CycleTimeAnalyzer do
  let(:owner) { User.create!(name: "Little", email: "little-cycle@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Cycle Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Cycle App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "calculates P50/P85/P95 lead times and distribution histogram bars" do
    fast = done_col.issues.create!(title: "Fast fix", priority: "critical")
    fast.update_columns(created_at: 6.hours.ago, updated_at: 1.hour.ago)

    slow = done_col.issues.create!(title: "Larger feature", priority: "medium")
    slow.update_columns(created_at: 5.days.ago, updated_at: 1.hour.ago)

    result = described_class.new(project: project).call

    expect(result[:sample_count]).to eq(2)
    expect(result[:p85_lead_hours]).to be > result[:p50_lead_hours]
    expect(result[:histogram].sum { |b| b[:count] }).to eq(2)
  end
end
