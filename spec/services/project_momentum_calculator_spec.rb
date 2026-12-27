require "rails_helper"

RSpec.describe ProjectMomentumCalculator do
  let(:owner) { User.create!(name: "Mom Lead", email: "mom-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Mom Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Mom App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "compares recent 14d throughput against prior 14d window" do
    done_col.issues.create!(title: "Recent 1", updated_at: 3.days.ago)
    done_col.issues.create!(title: "Recent 2", updated_at: 2.days.ago)
    done_col.issues.create!(title: "Prior 1", updated_at: 20.days.ago)

    report = described_class.new(project: project).call
    expect(report[:recent_14d]).to eq(2)
    expect(report[:prior_14d]).to eq(1)
    expect(report[:delta_pct]).to eq(100.0)
    expect(report[:trend]).to eq(:accelerating)
  end
end
