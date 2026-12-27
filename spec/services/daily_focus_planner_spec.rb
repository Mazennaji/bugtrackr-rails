require "rails_helper"

RSpec.describe DailyFocusPlanner do
  let(:user) { User.create!(name: "Focused Dev", email: "daily-focus@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Focus Team", owner: user) }
  let(:project) { team.projects.create!(name: "Focus App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  before { TeamMember.create!(team: team, user: user, role: "owner") }

  it "ranks overdue critical work into the morning deep-work block" do
    low_task = todo_col.issues.create!(title: "Minor copy tweak", priority: "low", assignee: user)
    urgent_task = todo_col.issues.create!(title: "Fix overdue prod alert", priority: "critical", assignee: user, due_date: 1.day.ago)

    plan = described_class.new(user: user).call

    expect(plan[:total_open]).to eq(2)
    expect(plan[:overdue_count]).to eq(1)
    expect(plan[:morning_block].first[:issue]).to eq(urgent_task)
    expect(plan[:morning_block].last[:issue]).to eq(low_task)
  end
end
