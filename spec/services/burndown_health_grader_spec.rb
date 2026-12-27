require "rails_helper"

RSpec.describe BurndownHealthGrader do
  let(:owner) { User.create!(name: "BG Lead", email: "bg-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BG Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BG App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "assigns an A grade when sprint completion is >=85%" do
    sprint = project.sprints.create!(name: "S1", status: "active")
    done_col.issues.create!(title: "Done", sprint: sprint)

    report = described_class.new(project: project).call
    expect(report[:grade]).to eq("A")
  end
end
