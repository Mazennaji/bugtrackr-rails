require "rails_helper"

RSpec.describe "Comment @mentions", type: :request do
  include ActiveJob::TestHelper

  let!(:alice) { User.create!(name: "Alice", email: "m_alice@example.com", password: "password123") }
  let!(:bob) { User.create!(name: "Bob", email: "m_bob@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Mentions", owner: alice) }
  let!(:project) { Project.create!(name: "App", team: team) }
  let!(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:issue) { Issue.create!(title: "Discuss fix", column: column) }

  before do
    TeamMember.create!(team: team, user: alice, role: "owner")
    TeamMember.create!(team: team, user: bob, role: "developer")
  end

  it "creates a notification for mentioned teammates when a comment is posted" do
    perform_enqueued_jobs do
      post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/comments",
           params: { body: "Can @m_bob take a look at this?" },
           headers: auth_headers(alice)
    end

    expect(response).to have_http_status(:created)
    expect(bob.notifications.unread.count).to eq(1)
    expect(alice.notifications.count).to eq(0)
  end
end
