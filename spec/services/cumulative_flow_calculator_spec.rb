require "rails_helper"

RSpec.describe CumulativeFlowCalculator do
  let(:owner) { User.create!(name: "Taiichi", email: "taiichi-cfd@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Flow Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Flow App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:prog_col) { project.columns.create!(name: "In Progress", position: 2) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 3) }

  it "builds daily cumulative stage rows and stacked SVG bands" do
    todo_col.issues.create!(title: "Task A", priority: "low")
    prog_col.issues.create!(title: "Task B", priority: "medium")
    done_col.issues.create!(title: "Task C", priority: "high")

    cfd = described_class.new(project: project, days_window: 7).call

    expect(cfd[:daily_rows].size).to eq(7)
    expect(cfd[:latest_total]).to eq(3)
    expect(cfd[:bands].size).to eq(3)
    expect(cfd[:bands].first[:polygon_points]).to be_present
  end
end
