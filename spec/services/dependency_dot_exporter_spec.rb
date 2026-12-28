require "rails_helper"

RSpec.describe DependencyDotExporter do
  let(:owner) { User.create!(name: "DD Lead", email: "dd-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "DD Team", owner: owner) }
  let(:project) { team.projects.create!(name: "DD App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "exports blocking dependencies in Graphviz DOT format" do
    blocker = todo_col.issues.create!(title: "Blocker")
    child = todo_col.issues.create!(title: "Child")
    IssueDependency.create!(issue: child, blocker: blocker)

    result = described_class.new(project: project).call
    expect(result[:edge_count]).to eq(1)
    expect(result[:dot]).to include("\"##{blocker.id}\" -> \"##{child.id}\"")
  end
end
