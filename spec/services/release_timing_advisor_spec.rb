require "rails_helper"

RSpec.describe ReleaseTimingAdvisor do
  let(:owner) { User.create!(name: "RelT Lead", email: "relt-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "RelT Team", owner: owner) }
  let(:project) { team.projects.create!(name: "RelT App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "advises caution on weekend releases even with zero critical issues" do
    saturday = Time.utc(2026, 12, 26, 12, 0, 0)
    report = described_class.new(project: project, now: saturday).call
    expect(report[:verdict]).to eq(:caution)
  end
end
