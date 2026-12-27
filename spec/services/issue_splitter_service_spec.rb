require "rails_helper"

RSpec.describe IssueSplitterService do
  let(:owner) { User.create!(name: "Split Lead", email: "split-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Split Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Split App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "spawns a companion issue from a source issue" do
    source = todo_col.issues.create!(title: "OAuth SSO Integration", priority: "high")
    splitter = described_class.new(project: project)

    companion = splitter.spawn_companion!(source, suffix: "QA", actor: owner)
    expect(companion).to be_persisted
    expect(companion.title).to eq("[QA] OAuth SSO Integration")
  end
end
