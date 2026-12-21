require "rails_helper"

RSpec.describe CollaborationAnalyzer do
  let(:alice) { User.create!(name: "Alice Smith", email: "alice-collab@example.com", password: "password123") }
  let(:bob) { User.create!(name: "Bob Jones", email: "bob-collab@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Collab Team", owner: alice) }
  let(:project) { team.projects.create!(name: "Collab App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:silo_label) { project.labels.create!(name: "AuthCore", color: "#ef4444") }

  before do
    TeamMember.create!(team: team, user: alice, role: "owner")
    TeamMember.create!(team: team, user: bob, role: "developer")
  end

  it "computes collaboration pairs, SVG chord coordinates, and bus-factor silos" do
    shared_issue = todo_col.issues.create!(title: "Shared feature", priority: "high", assignee: alice)
    shared_issue.comments.create!(user: bob, body: "Reviewed and added benchmarks")

    silo_issue = todo_col.issues.create!(title: "Solo auth task", priority: "critical", assignee: alice)
    silo_issue.labels << silo_label

    report = described_class.new(project: project, team: team).call

    expect(report[:active_links_count]).to eq(1)
    expect(report[:top_pairs].first[:weight]).to be >= 2
    expect(report[:silos].map { |s| s[:label] }).to include(silo_label)
    expect(report[:network][:nodes].size).to eq(2)
  end
end
