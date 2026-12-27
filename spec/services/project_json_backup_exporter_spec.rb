require "rails_helper"

RSpec.describe ProjectJsonBackupExporter do
  let(:owner) { User.create!(name: "Json Lead", email: "json-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Json Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Json App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "exports full project structure and issues as valid JSON" do
    todo_col.issues.create!(title: "Exported item", priority: "high")

    pack = described_class.new(project: project).call
    parsed = JSON.parse(pack[:json])
    expect(pack[:issue_count]).to eq(1)
    expect(parsed["issues"].first["title"]).to eq("Exported item")
  end
end
