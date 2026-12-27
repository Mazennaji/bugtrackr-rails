require "rails_helper"

RSpec.describe BulkPriorityDowngrader do
  let(:owner) { User.create!(name: "BD2 Lead", email: "bd2-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BD2 Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BD2 App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "downgrades stale high-priority issues to medium" do
    stale = todo_col.issues.create!(title: "Stale high", priority: "high", updated_at: 30.days.ago)

    downgrader = described_class.new(project: project, stale_days: 21)
    expect(downgrader.call[:candidate_count]).to eq(1)

    expect(downgrader.downgrade!(issue_ids: [ stale.id ], actor: owner)).to eq(1)
    expect(stale.reload.priority).to eq("medium")
  end
end
