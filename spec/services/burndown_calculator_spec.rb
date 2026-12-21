require "rails_helper"

RSpec.describe BurndownCalculator do
  let(:owner) { User.create!(name: "Grace", email: "grace-burndown@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Burndown Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Burndown App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let(:sprint) do
    project.sprints.create!(
      name: "Sprint 1",
      status: "active",
      starts_at: 4.days.ago,
      ends_at: 3.days.from_now
    )
  end

  it "generates daily ideal vs actual series and SVG polyline coordinates" do
    todo_col.issues.create!(title: "Remaining item", priority: "high", sprint: sprint)
    done_col.issues.create!(title: "Completed item", priority: "medium", sprint: sprint)

    result = described_class.new(sprint: sprint, done_column_id: done_col.id).call

    expect(result[:total_scope]).to eq(2)
    expect(result[:completed_now]).to eq(1)
    expect(result[:remaining_now]).to eq(1)
    expect(result[:series].size).to eq(8)
    expect(result[:chart][:ideal_points]).to be_present
    expect(result[:chart][:actual_points]).to be_present
  end
end
