require "rails_helper"

RSpec.describe QuestionRadarScanner do
  let(:asker) { User.create!(name: "Curious Dev", email: "asker-q@example.com", password: "password123") }
  let(:owner) { User.create!(name: "Owner Dev", email: "owner-q@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Question Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Question App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "detects unanswered discussion questions and clears them once another teammate replies" do
    open_q = todo_col.issues.create!(title: "API rate limit policy", priority: "high", assignee: owner)
    open_q.comments.create!(user: asker, body: "Should unauthenticated requests cap at 60/min?")

    answered_q = todo_col.issues.create!(title: "Cache TTL config", priority: "medium", assignee: owner)
    answered_q.comments.create!(user: asker, body: "Is 15 minutes okay?")
    answered_q.comments.create!(user: owner, body: "Yes, 15 minutes works great.")

    radar = described_class.new(project: project, current_user: owner).call

    expect(radar[:total_count]).to eq(1)
    expect(radar[:awaiting_me_count]).to eq(1)
    expect(radar[:items].first[:issue]).to eq(open_q)
  end
end
