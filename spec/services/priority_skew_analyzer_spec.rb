require "rails_helper"

RSpec.describe PrioritySkewAnalyzer do
  let(:owner) { User.create!(name: "Skew Lead", email: "skew-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Skew Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Skew App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "detects priority inflation when over half of open issues are high or critical" do
    3.times { |i| todo_col.issues.create!(title: "High #{i}", priority: "high") }
    todo_col.issues.create!(title: "Low 1", priority: "low")

    report = described_class.new(project: project).call
    expect(report[:urgent_pct]).to eq(75.0)
    expect(report[:priority_inflation]).to be(true)
  end
end
