require "rails_helper"

RSpec.describe SlaBreachScanner do
  it "identifies stale high and critical issues past threshold" do
    owner = User.create!(name: "SLA Owner", email: "sla_owner@example.com", password: "Password123!")
    team = Team.create!(name: "SLA Team", owner: owner)
    project = team.projects.create!(name: "SLA Project")
    column = project.columns.create!(name: "To Do", position: 1)
    issue = column.issues.create!(title: "Urgent outage", priority: "critical")
    issue.update_column(:updated_at, 10.days.ago)

    result = described_class.new(project: project, threshold_days: 7).call
    expect(result[:breach_count]).to eq(1)
    expect(result[:breaches].first[:id]).to eq(issue.id)
  end
end
