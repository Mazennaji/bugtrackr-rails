require "rails_helper"

RSpec.describe DormantIssueDetector do
  let(:owner) { User.create!(name: "Dorm Lead", email: "dorm-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Dorm Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Dorm App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "detects stale issues and supports nudging or archiving" do
    stale = todo_col.issues.create!(title: "Old bug", updated_at: 20.days.ago)
    todo_col.issues.create!(title: "Fresh bug", updated_at: 1.day.ago)

    detector = described_class.new(project: project, stale_days: 14)
    expect(detector.call[:dormant_count]).to eq(1)

    detector.nudge!(stale, actor: owner)
    expect(stale.comments.last.body).to include("Dormancy Check")

    expect(detector.archive!(stale, actor: owner)).to be(true)
    expect(stale.reload.column_id).to eq(done_col.id)
  end
end
