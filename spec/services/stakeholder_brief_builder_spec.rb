require "rails_helper"

RSpec.describe StakeholderBriefBuilder do
  let(:owner) { User.create!(name: "PM Lead", email: "stakeholder-pm@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Brief Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Enterprise Portal") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "determines RAG status and generates audience-specific Markdown updates" do
    done_col.issues.create!(title: "Launched SSO login", priority: "high", assignee: owner)
    todo_col.issues.create!(title: "Audit export speed", priority: "medium", due_date: 3.days.from_now)

    exec_brief = described_class.new(project: project, audience: "executive").call
    client_brief = described_class.new(project: project, audience: "client").call

    expect(exec_brief[:rag_status]).to eq("GREEN")
    expect(exec_brief[:markdown]).to include("Executive Stakeholder Brief: Enterprise Portal")
    expect(client_brief[:markdown]).to include("Client Delivery Update: Enterprise Portal")
    expect(client_brief[:markdown]).not_to include("## Attention & Escalation Items")
  end
end
