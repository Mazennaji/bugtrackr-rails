require "rails_helper"

RSpec.describe ApiSnippetGenerator do
  let(:user) { User.create!(name: "API Dev", email: "api-snip@example.com", password: "password123") }
  let(:team) { Team.create!(name: "API Team", owner: user) }
  let(:project) { team.projects.create!(name: "API Project") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "mints a valid JWT token and builds workspace-scoped cURL commands" do
    pack = described_class.new(
      user: user,
      team: team,
      project: project,
      base_url: "http://127.0.0.1:3000",
      ttl_hours: 24
    ).call

    decoded = JsonWebToken.decode(pack[:token])
    expect(decoded[:user_id]).to eq(user.id)
    expect(pack[:snippets].size).to eq(5)
    expect(pack[:snippets].first[:endpoint]).to include("/teams/#{team.id}/projects/#{project.id}/board")
  end
end
