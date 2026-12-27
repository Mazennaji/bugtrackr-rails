require "rails_helper"

RSpec.describe DueDateClusterMapper do
  let(:owner) { User.create!(name: "DC Lead", email: "dc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "DC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "DC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "groups dated open issues into overdue, this week, next week, and later" do
    todo_col.issues.create!(title: "Late", due_date: 2.days.ago.to_date)
    todo_col.issues.create!(title: "Far", due_date: 30.days.from_now.to_date)

    result = described_class.new(project: project).call
    expect(result[:buckets][:overdue].size).to eq(1)
    expect(result[:buckets][:later].size).to eq(1)
    expect(result[:total_dated]).to eq(2)
  end
end
