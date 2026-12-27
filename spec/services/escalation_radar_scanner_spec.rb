require "rails_helper"

RSpec.describe EscalationRadarScanner do
  let(:owner) { User.create!(name: "Esc Lead", email: "esc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Esc Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Esc App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "flags urgency keywords in comments and bumps priority to critical" do
    issue = todo_col.issues.create!(title: "Checkout button", priority: "medium")
    issue.comments.create!(user: owner, body: "This is causing an urgent production outage, need hotfix asap.")

    scanner = described_class.new(project: project)
    report = scanner.call

    expect(report[:signal_count]).to eq(1)
    expect(report[:signals].first[:keywords]).to include("urgent", "outage", "hotfix", "asap")

    scanner.bump_to_critical!(issue, actor: owner)
    expect(issue.reload.priority).to eq("critical")
  end
end
