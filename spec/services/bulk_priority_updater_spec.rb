require "rails_helper"

RSpec.describe BulkPriorityUpdater do
  let(:owner) { User.create!(name: "BlkP Lead", email: "blkp-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BlkP Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BlkP App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "batch-updates priority on selected open issues" do
    i1 = todo_col.issues.create!(title: "Unset 1")
    i2 = todo_col.issues.create!(title: "Unset 2")

    updater = described_class.new(project: project)
    expect(updater.call[:unset_count]).to eq(2)

    count = updater.apply!(issue_ids: [ i1.id, i2.id ], priority: "high", actor: owner)
    expect(count).to eq(2)
    expect(i1.reload.priority).to eq("high")
  end
end
