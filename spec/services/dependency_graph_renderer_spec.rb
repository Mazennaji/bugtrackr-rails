require "rails_helper"

RSpec.describe DependencyGraphRenderer do
  let(:owner) { User.create!(name: "Dijkstra", email: "dijkstra-dag@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Graph Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Graph App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "assigns topological layers and Bezier SVG edges across linked issues" do
    root_issue = done_col.issues.create!(title: "Provision database", priority: "high")
    mid_issue = todo_col.issues.create!(title: "Build API endpoints", priority: "critical")
    leaf_issue = todo_col.issues.create!(title: "Ship client integration", priority: "medium")

    mid_issue.issue_dependencies.create!(blocker: root_issue)
    leaf_issue.issue_dependencies.create!(blocker: mid_issue)

    graph = described_class.new(project: project).call

    expect(graph[:node_count]).to eq(3)
    expect(graph[:edge_count]).to eq(2)
    expect(graph[:cycle_count]).to eq(0)

    layers = graph[:nodes].to_h { |n| [ n[:issue].id, n[:layer] ] }
    expect(layers[root_issue.id]).to eq(0)
    expect(layers[mid_issue.id]).to eq(1)
    expect(layers[leaf_issue.id]).to eq(2)
  end
end
