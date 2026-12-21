require "rails_helper"

RSpec.describe IncidentCommander do
  let(:owner) { User.create!(name: "Commander", email: "cmd-incident@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SRE Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Core API") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:prog_col) { project.columns.create!(name: "In Progress", position: 2) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 3) }

  it "declares a critical incident in the active stage with 4 standard response subtasks" do
    commander = described_class.new(project: project, team: team)
    incident = commander.declare!(
      title: "Database replica lag spike",
      summary: "Read queries elevated above 400ms",
      lead_user: owner,
      actor: owner
    )

    expect(incident.priority).to eq("critical")
    expect(incident.column).to eq(prog_col)
    expect(incident.subtasks.count).to eq(4)

    war_room = commander.call
    expect(war_room[:active_count]).to eq(1)
  end
end
