require "rails_helper"

RSpec.describe SprintVelocityForecaster do
  let(:owner) { User.create!(name: "SV Lead", email: "sv-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SV Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SV App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "forecasts velocity from the last 3 completed sprints" do
    s1 = project.sprints.create!(name: "S1", status: "completed")
    s2 = project.sprints.create!(name: "S2", status: "completed")
    done_col.issues.create!(title: "A", sprint: s1)
    done_col.issues.create!(title: "B", sprint: s1)
    done_col.issues.create!(title: "C", sprint: s2)

    result = described_class.new(project: project).call
    expect(result[:forecast_velocity]).to eq(1.5)
  end
end
