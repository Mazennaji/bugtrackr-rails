require "rails_helper"

RSpec.describe CrunchRadarAnalyzer do
  let(:owner) { User.create!(name: "Crunch Lead", email: "crunch-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Crunch Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Crunch App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "detects crunch days with 3 or more due issues" do
    target_date = 3.days.from_now
    3.times { |i| todo_col.issues.create!(title: "Due #{i}", due_date: target_date) }

    report = described_class.new(project: project).call
    expect(report[:crunch_days]).to eq(1)
  end
end
