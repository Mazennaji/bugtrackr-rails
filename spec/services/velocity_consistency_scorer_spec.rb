require "rails_helper"

RSpec.describe VelocityConsistencyScorer do
  let(:owner) { User.create!(name: "VC Lead", email: "vc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "VC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "VC App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "computes 100% consistency when completed sprints have identical throughput" do
    s1 = project.sprints.create!(name: "S1", status: "completed")
    s2 = project.sprints.create!(name: "S2", status: "completed")
    2.times { |i| done_col.issues.create!(title: "A#{i}", sprint: s1) }
    2.times { |i| done_col.issues.create!(title: "B#{i}", sprint: s2) }

    report = described_class.new(project: project).call
    expect(report[:consistency_score]).to eq(100.0)
  end
end
