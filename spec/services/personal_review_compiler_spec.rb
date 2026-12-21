require "rails_helper"

RSpec.describe PersonalReviewCompiler do
  let(:user) { User.create!(name: "Evelyn", email: "evelyn-review@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Review Team", owner: user) }
  let(:project) { team.projects.create!(name: "Review App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  before { TeamMember.create!(team: team, user: user, role: "owner") }

  it "aggregates shipped work, logged hours, comments, and Markdown 1:1 notes" do
    shipped = done_col.issues.create!(title: "Shipped auth overhaul", priority: "critical", assignee: user)
    shipped.worklogs.create!(user: user, minutes: 90, logged_at: Time.current)
    shipped.comments.create!(user: user, body: "Deployed cleanly")
    todo_col.issues.create!(title: "Next sprint task", priority: "medium", assignee: user)

    review = described_class.new(user: user, days_window: 30).call

    expect(review[:shipped]).to include(shipped)
    expect(review[:high_impact].size).to eq(1)
    expect(review[:logged_hours]).to eq(1.5)
    expect(review[:markdown]).to include("Shipped auth overhaul")
  end
end
