require "rails_helper"

RSpec.describe GanttTimelineBuilder do
  let(:owner) { User.create!(name: "Henry Gantt", email: "gantt-chart@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Gantt Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Gantt App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "generates SVG Gantt bar coordinates and detects same-day assignee deadline collisions" do
    due = 2.days.from_now
    todo_col.issues.create!(title: "Task One", priority: "critical", assignee: owner, due_date: due)
    todo_col.issues.create!(title: "Task Two", priority: "high", assignee: owner, due_date: due)

    gantt = described_class.new(project: project, horizon_days: 28).call

    expect(gantt[:bars].size).to eq(2)
    expect(gantt[:collisions].size).to eq(1)
    expect(gantt[:collisions].first[:assignee]).to eq(owner)
    expect(gantt[:today_x]).to be > gantt[:label_col_w]
  end
end
