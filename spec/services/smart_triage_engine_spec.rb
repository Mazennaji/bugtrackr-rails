require "rails_helper"

RSpec.describe SmartTriageEngine do
  let(:owner) { User.create!(name: "Linus", email: "linus-triage@example.com", password: "password123") }
  let(:dev) { User.create!(name: "Margaret", email: "margaret-triage@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Triage Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Triage App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let!(:sec_label) { project.labels.create!(name: "Security", color: "#a855f7") }

  before do
    TeamMember.create!(team: team, user: owner, role: "owner")
    TeamMember.create!(team: team, user: dev, role: "developer")
  end

  it "classifies critical security keywords, matches labels, and applies triage" do
    issue = todo_col.issues.create!(title: "JWT auth vulnerability and crash on login", priority: "medium")

    engine = described_class.new(project: project, team: team)
    report = engine.call
    rec = report[:recommendations].first

    expect(rec[:suggested_priority]).to eq("critical")
    expect(rec[:suggested_labels]).to include(sec_label)
    expect(rec[:suggested_assignee]).to be_present

    engine.apply_to_issue!(issue, actor: owner)
    issue.reload
    expect(issue.priority).to eq("critical")
    expect(issue.assignee).to be_present
    expect(issue.labels).to include(sec_label)
  end
end
