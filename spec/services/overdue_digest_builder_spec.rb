require "rails_helper"

RSpec.describe OverdueDigestBuilder do
  let(:owner) { User.create!(name: "Due Lead", email: "due-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Due Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Due App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "buckets overdue issues and generates markdown digest" do
    todo_col.issues.create!(title: "Late report", due_date: 5.days.ago, assignee: owner)

    report = described_class.new(project: project).call
    expect(report[:overdue_count]).to eq(1)
    expect(report[:entries].first[:bucket]).to eq("4-7 days")
    expect(report[:markdown]).to include("Late report")
  end
end
