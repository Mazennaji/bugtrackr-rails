require "rails_helper"

RSpec.describe IssueAgingCalculator do
  let(:owner) { User.create!(name: "Age Lead", email: "age-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Age Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Age App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "buckets open issues into age bands" do
    todo_col.issues.create!(title: "Fresh", created_at: 1.day.ago)
    todo_col.issues.create!(title: "Ancient", created_at: 40.days.ago)

    report = described_class.new(project: project).call
    expect(report[:total_open]).to eq(2)
    expect(report[:buckets]["0-3 days"]).to eq(1)
    expect(report[:buckets]["30+ days"]).to eq(1)
  end
end
