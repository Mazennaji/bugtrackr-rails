require "rails_helper"

RSpec.describe WeekdayThroughputAnalyzer do
  let(:owner) { User.create!(name: "WT Lead", email: "wt-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "WT Team", owner: owner) }
  let(:project) { team.projects.create!(name: "WT App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "aggregates completed issues by weekday" do
    done_col.issues.create!(title: "Shipped Monday", updated_at: Time.utc(2026, 12, 21, 12, 0, 0))

    report = described_class.new(project: project).call
    expect(report[:peak_day]).to eq("Monday")
    expect(report[:peak_count]).to eq(1)
  end
end
