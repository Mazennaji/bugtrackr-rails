require "rails_helper"

RSpec.describe BulkIssueArchiver do
  let(:owner) { User.create!(name: "Arc Lead", email: "arc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Arc Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Arc App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "finds stale low-priority issues and archives selected ones to Done" do
    stale = todo_col.issues.create!(title: "Old low task", priority: "low", updated_at: 45.days.ago)

    archiver = described_class.new(project: project, stale_days: 30)
    expect(archiver.call[:candidate_count]).to eq(1)

    count = archiver.archive_selected!(issue_ids: [ stale.id ], actor: owner)
    expect(count).to eq(1)
    expect(stale.reload.column_id).to eq(done_col.id)
  end
end
