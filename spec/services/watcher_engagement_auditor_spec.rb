require "rails_helper"

RSpec.describe WatcherEngagementAuditor do
  let(:owner) { User.create!(name: "Wat Lead", email: "wat-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Wat Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Wat App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "identifies critical/high issues without watchers" do
    todo_col.issues.create!(title: "Unwatched outage", priority: "critical")

    report = described_class.new(project: project).call
    expect(report[:blind_spot_count]).to eq(1)
  end
end
