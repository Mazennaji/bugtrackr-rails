require "rails_helper"

RSpec.describe ProjectCompletionEtaEstimator do
  let(:owner) { User.create!(name: "ETA Lead", email: "eta-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "ETA Team", owner: owner) }
  let(:project) { team.projects.create!(name: "ETA App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "estimates weeks remaining based on 30d completion velocity" do
    5.times { |i| done_col.issues.create!(title: "Done #{i}", updated_at: 2.days.ago) }
    3.times { |i| todo_col.issues.create!(title: "Open #{i}") }

    report = described_class.new(project: project).call
    expect(report[:done_last_30d]).to eq(5)
    expect(report[:estimated_weeks]).to be >= 1
  end
end
