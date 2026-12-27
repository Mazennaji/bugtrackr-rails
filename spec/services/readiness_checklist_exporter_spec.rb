require "rails_helper"

RSpec.describe ReadinessChecklistExporter do
  let(:owner) { User.create!(name: "RC Lead", email: "rc-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "RC Team", owner: owner) }
  let(:project) { team.projects.create!(name: "RC App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "compiles a launch readiness markdown packet" do
    pack = described_class.new(project: project, team: team, user: owner).call
    expect(pack[:markdown]).to include("Launch Readiness Packet: RC App")
    expect(pack[:signal]).to eq(:green)
  end
end
