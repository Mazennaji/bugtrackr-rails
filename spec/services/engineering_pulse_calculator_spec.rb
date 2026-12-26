require "rails_helper"

RSpec.describe EngineeringPulseCalculator do
  let(:owner) { User.create!(name: "Nicole", email: "dora-pulse@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Pulse Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Pulse App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "calculates delivery frequency, lead time, defect ratio, and MTTR indicators" do
    feat = done_col.issues.create!(title: "Add billing export", priority: "medium")
    feat.update_columns(created_at: 10.hours.ago, updated_at: 1.hour.ago)

    hotfix = done_col.issues.create!(title: "Fix critical auth crash", priority: "critical")
    hotfix.update_columns(created_at: 6.hours.ago, updated_at: 1.hour.ago)

    pulse = described_class.new(project: project, days_window: 14).call

    expect(pulse[:shipped_count]).to eq(2)
    expect(pulse[:weekly_frequency]).to eq(1.0)
    expect(pulse[:defect_ratio_pct]).to eq(50.0)
    expect(pulse[:mttr_hours]).to be > 0
    expect(pulse[:weekly_bars].size).to eq(6)
  end
end
