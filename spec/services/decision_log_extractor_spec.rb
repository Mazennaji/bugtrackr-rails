require "rails_helper"

RSpec.describe DecisionLogExtractor do
  let(:owner) { User.create!(name: "Architect", email: "adr-owner@example.com", password: "password123") }
  let(:team) { Team.create!(name: "ADR Team", owner: owner) }
  let(:project) { team.projects.create!(name: "ADR App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "records tagged decisions on issues and compiles an ADR Markdown log" do
    issue = todo_col.issues.create!(title: "Webhook retry architecture", priority: "high")
    issue.comments.create!(user: owner, body: "Regular discussion comment")

    extractor = described_class.new(project: project)
    extractor.record!(
      issue: issue,
      author: owner,
      summary: "Cap retries at 5 attempts with jitter",
      rationale: "Prevents thundering herd on downstream receivers"
    )

    log = extractor.call
    expect(log[:count]).to eq(1)
    expect(log[:decisions].first[:summary]).to include("Cap retries at 5 attempts")
    expect(log[:markdown]).to include("ADR-001")
  end
end
