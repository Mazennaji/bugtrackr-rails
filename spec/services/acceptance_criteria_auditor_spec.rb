require "rails_helper"

RSpec.describe AcceptanceCriteriaAuditor do
  let(:owner) { User.create!(name: "AC Lead", email: "ac-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "AC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "AC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "audits acceptance criteria coverage across open issues" do
    todo_col.issues.create!(title: "With AC", description: "Acceptance Criteria: returns 200")
    todo_col.issues.create!(title: "Missing AC", description: "Just a note")

    report = described_class.new(project: project).call
    expect(report[:covered_count]).to eq(1)
    expect(report[:missing_count]).to eq(1)
    expect(report[:coverage_pct]).to eq(50.0)
  end
end
