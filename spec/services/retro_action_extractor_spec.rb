require "rails_helper"

RSpec.describe RetroActionExtractor do
  let(:owner) { User.create!(name: "Retro Lead", email: "retro-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Retro Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Retro App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "extracts action items from comments and promotes one to an issue" do
    issue = todo_col.issues.create!(title: "Sprint 4 Retro", priority: "medium")
    issue.comments.create!(user: owner, body: "TODO: Automate staging smoke tests\n- [ ] Document rollback runbook")

    extractor = described_class.new(project: project)
    report = extractor.call

    expect(report[:total_items]).to eq(2)
    promoted = extractor.promote_to_issue!(title: report[:items].first[:text], column: todo_col, actor: owner, source_issue: issue)
    expect(promoted).to be_persisted
    expect(promoted.description).to include("Issue ##{issue.id}")
  end
end
