require "rails_helper"

RSpec.describe ExecutiveSummaryBuilder do
  let(:owner) { User.create!(name: "Exec Lead", email: "exec-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Exec Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Exec App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "compiles open, completed, and critical counts into an executive markdown brief" do
    todo_col.issues.create!(title: "Crit", priority: "critical")
    done_col.issues.create!(title: "Shipped")

    summary = described_class.new(project: project, team: team).call
    expect(summary[:open_count]).to eq(1)
    expect(summary[:done_count]).to eq(1)
    expect(summary[:critical_open]).to eq(1)
    expect(summary[:markdown]).to include("Exec App")
  end
end
