require "rails_helper"

RSpec.describe VelocityMovingAverageCalculator do
  let(:owner) { User.create!(name: "MA2 Lead", email: "ma2-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "MA2 Team", owner: owner) }
  let(:project) { team.projects.create!(name: "MA2 App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "computes 3-sprint and 5-sprint moving averages" do
    s1 = project.sprints.create!(name: "S1", status: "completed")
    s2 = project.sprints.create!(name: "S2", status: "completed")
    2.times { |i| done_col.issues.create!(title: "A#{i}", sprint: s1) }
    4.times { |i| done_col.issues.create!(title: "B#{i}", sprint: s2) }

    report = described_class.new(project: project).call
    expect(report[:ma3]).to eq(3.0)
  end
end
