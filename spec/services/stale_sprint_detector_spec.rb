require "rails_helper"

RSpec.describe StaleSprintDetector do
  let(:owner) { User.create!(name: "SS Lead", email: "ss-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SS Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SS App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "detects active sprints whose ends_at has passed" do
    sprint = project.sprints.create!(name: "Overdue Sprint", status: "active", starts_at: 14.days.ago, ends_at: 2.days.ago)
    todo_col.issues.create!(title: "Leftover task", sprint: sprint)

    result = described_class.new(project: project).call
    expect(result[:count]).to eq(1)
    expect(result[:rows].first[:open_count]).to eq(1)
  end
end
