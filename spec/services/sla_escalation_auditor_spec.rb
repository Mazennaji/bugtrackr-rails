require "rails_helper"

RSpec.describe SlaEscalationAuditor do
  let(:owner) { User.create!(name: "SLA Lead", email: "sla-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SLA Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SLA App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "detects breached and healthy issues and escalates priority" do
    breached_issue = todo_col.issues.create!(
      title: "Auth outage",
      priority: "high",
      created_at: 30.hours.ago
    )
    todo_col.issues.create!(
      title: "Minor spacing",
      priority: "low",
      created_at: 2.hours.ago
    )
    done_col.issues.create!(
      title: "Already shipped",
      priority: "critical",
      created_at: 48.hours.ago
    )

    auditor = described_class.new(project: project)
    report = auditor.call

    expect(report[:total_active]).to eq(2)
    expect(report[:breached_count]).to eq(1)
    expect(report[:compliance_rate]).to eq(50.0)

    new_priority = auditor.escalate!(breached_issue, actor: owner)
    expect(new_priority).to eq("critical")
    expect(breached_issue.reload.priority).to eq("critical")
    expect(breached_issue.comments.last.body).to include("SLA Escalation")
  end
end
