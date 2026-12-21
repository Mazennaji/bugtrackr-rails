require "rails_helper"

RSpec.describe ProjectDossierExporter do
  let(:owner) { User.create!(name: "Knuth", email: "knuth-dossier@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Dossier Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Dossier App", description: "Core platform") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  before { TeamMember.create!(team: team, user: owner, role: "owner") }

  it "compiles structured project metrics and a complete Markdown engineering dossier" do
    todo_col.issues.create!(title: "Urgent task", priority: "critical")
    done_col.issues.create!(title: "Finished task", priority: "medium")

    result = described_class.new(project: project, team: team).call

    expect(result[:total_issues]).to eq(2)
    expect(result[:completion_pct]).to eq(50)
    expect(result[:markdown]).to include("# Project Engineering Dossier: Dossier App")
    expect(result[:markdown]).to include("Urgent task")
  end
end
