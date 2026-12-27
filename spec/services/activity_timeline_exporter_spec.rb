require "rails_helper"

RSpec.describe ActivityTimelineExporter do
  let(:owner) { User.create!(name: "AT Lead", email: "at-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "AT Team", owner: owner) }
  let(:project) { team.projects.create!(name: "AT App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "exports recent activity events as markdown" do
    issue = todo_col.issues.create!(title: "Logged event")
    issue.record_activity!(user: owner, action: "created")

    pack = described_class.new(project: project).call
    expect(pack[:event_count]).to eq(1)
    expect(pack[:markdown]).to include("Logged event")
  end
end
