require "rails_helper"

RSpec.describe "Api::V1::CommentReactions", type: :request do
  let!(:user) { User.create!(name: "Alice", email: "react@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "React Team", owner: user) }
  let!(:project) { Project.create!(name: "App", team: team) }
  let!(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let!(:issue) { Issue.create!(title: "Nice PR", column: column) }
  let!(:comment) { Comment.create!(issue: issue, user: user, body: "Ship it!") }

  before do
    TeamMember.create!(team: team, user: user, role: "developer")
  end

  it "adds, lists grouped counts, and removes emoji reactions on comments" do
    post "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/comments/#{comment.id}/reactions",
         params: { emoji: "rocket" },
         headers: auth_headers(user)
    expect(response).to have_http_status(:created)

    get "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/comments/#{comment.id}/reactions",
        headers: auth_headers(user)
    expect(json_body.dig("counts", "rocket")).to eq(1)

    delete "/api/v1/teams/#{team.id}/projects/#{project.id}/issues/#{issue.id}/comments/#{comment.id}/reactions/rocket",
           headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(comment.reload.reactions).to be_empty
  end
end
