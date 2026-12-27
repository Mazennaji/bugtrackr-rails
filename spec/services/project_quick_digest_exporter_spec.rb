require "rails_helper"

RSpec.describe ProjectQuickDigestExporter do
  let(:owner) { User.create!(name: "QD Lead", email: "qd-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "QD Team", owner: owner) }
  let(:project) { team.projects.create!(name: "QD App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "builds a markdown standup digest with open and overdue counts" do
    todo_col.issues.create!(title: "Overdue item", due_date: 1.day.ago.to_date)

    result = described_class.new(project: project).call
    expect(result[:open_count]).to eq(1)
    expect(result[:overdue_count]).to eq(1)
    expect(result[:markdown]).to include("# Daily Standup Digest: QD App")
  end
end
