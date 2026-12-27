require "rails_helper"

RSpec.describe BulkLabelAssigner do
  let(:owner) { User.create!(name: "BL Lead", email: "bl-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BL Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BL App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "batch-assigns a label to multiple open issues" do
    lbl = project.labels.create!(name: "Security", color: "#ef4444")
    i1 = todo_col.issues.create!(title: "XSS check")
    i2 = todo_col.issues.create!(title: "CSRF check")

    added = described_class.new(project: project).apply!(issue_ids: [ i1.id, i2.id ], label: lbl, actor: owner)
    expect(added).to eq(2)
    expect(i1.labels.reload).to include(lbl)
  end
end
