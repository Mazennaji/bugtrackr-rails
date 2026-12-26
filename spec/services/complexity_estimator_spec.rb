require "rails_helper"

RSpec.describe ComplexityEstimator do
  let(:owner) { User.create!(name: "Fibonacci", email: "fibo-est@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Sizing Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Sizing App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "assigns Fibonacci story points and splits unchecked epic subtasks into child issues" do
    epic = todo_col.issues.create!(title: "Rebuild billing subsystem", priority: "critical", description: "x" * 400)
    4.times { |idx| epic.subtasks.create!(title: "Milestone step #{idx + 1}", position: idx + 1) }

    estimator = described_class.new(project: project)
    report = estimator.call
    expect(report[:rows].first[:points]).to be >= 8

    children = estimator.split_subtasks!(epic, actor: owner)
    expect(children.size).to eq(4)
    expect(epic.reload.blockers.count).to eq(4)
    expect(epic.subtasks.where(completed: false).count).to eq(0)
  end
end
