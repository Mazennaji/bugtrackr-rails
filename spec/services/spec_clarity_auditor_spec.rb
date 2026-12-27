require "rails_helper"

RSpec.describe SpecClarityAuditor do
  let(:owner) { User.create!(name: "SC Lead", email: "sc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "audits open issue description lengths against min_chars" do
    todo_col.issues.create!(title: "Detailed", description: "This issue has a complete technical specification.")
    todo_col.issues.create!(title: "Short", description: "Fix it")

    report = described_class.new(project: project, min_chars: 30).call
    expect(report[:unclear_count]).to eq(1)
    expect(report[:clarity_pct]).to eq(50.0)
  end
end
