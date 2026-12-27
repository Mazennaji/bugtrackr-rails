require "rails_helper"

RSpec.describe UnlinkedBlockerDetector do
  let(:owner) { User.create!(name: "UB2 Lead", email: "ub2-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "UB2 Team", owner: owner) }
  let(:project) { team.projects.create!(name: "UB2 App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "flags issues mentioning blocked by without formal dependency links" do
    suspect = todo_col.issues.create!(title: "Deploy API", description: "Currently blocked by schema migration")

    result = described_class.new(project: project).call
    expect(result[:count]).to eq(1)
    expect(result[:suspects]).to include(suspect)
  end
end
