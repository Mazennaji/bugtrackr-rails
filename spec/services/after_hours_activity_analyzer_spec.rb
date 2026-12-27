require "rails_helper"

RSpec.describe AfterHoursActivityAnalyzer do
  let(:owner) { User.create!(name: "AH Lead", email: "ah-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "AH Team", owner: owner) }
  let(:project) { team.projects.create!(name: "AH App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "counts comments posted outside standard hours" do
    issue = todo_col.issues.create!(title: "Late deploy")
    late_time = Time.utc(2026, 12, 24, 22, 30, 0)
    work_time = Time.utc(2026, 12, 24, 14, 0, 0)
    issue.comments.create!(user: owner, body: "Hotfix deployed", created_at: late_time)
    issue.comments.create!(user: owner, body: "Normal review", created_at: work_time)

    report = described_class.new(project: project, days_window: 30).call
    expect(report[:total_comments]).to eq(2)
    expect(report[:after_hours_count]).to eq(1)
    expect(report[:after_hours_pct]).to eq(50.0)
  end
end
