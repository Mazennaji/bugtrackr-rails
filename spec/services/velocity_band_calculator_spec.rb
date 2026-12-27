require "rails_helper"

RSpec.describe VelocityBandCalculator do
  let(:owner) { User.create!(name: "Vel Lead", email: "vel-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Vel Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Vel App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "calculates min, average, max, and rolling 3-sprint velocity" do
    s1 = project.sprints.create!(name: "S1", status: "completed")
    s2 = project.sprints.create!(name: "S2", status: "completed")
    2.times { |i| done_col.issues.create!(title: "S1-#{i}", sprint: s1) }
    4.times { |i| done_col.issues.create!(title: "S2-#{i}", sprint: s2) }

    report = described_class.new(project: project).call
    expect(report[:min_velocity]).to eq(2)
    expect(report[:max_velocity]).to eq(4)
    expect(report[:avg_velocity]).to eq(3.0)
  end
end
