require "rails_helper"

RSpec.describe ChangelogGenerator do
  let(:owner) { User.create!(name: "Release Lead", email: "rel-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Release Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Release App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "categorizes completed issues into changelog sections and generates markdown" do
    done_col.issues.create!(title: "Fix login crash on Safari", priority: "high", assignee: owner)
    done_col.issues.create!(title: "Add dark mode toggle", priority: "medium", assignee: owner)
    done_col.issues.create!(title: "Rotate JWT secret keys", priority: "critical", assignee: owner)
    todo_col.issues.create!(title: "Still in backlog", priority: "low")

    pack = described_class.new(project: project, days_window: 30).call

    expect(pack[:total_completed]).to eq(3)
    expect(pack[:sections][:fixes].size).to eq(1)
    expect(pack[:sections][:features].size).to eq(1)
    expect(pack[:sections][:breaking].size).to eq(1)
    expect(pack[:contributors]).to include(owner)
    expect(pack[:markdown]).to include("## Bug Fixes")
    expect(pack[:markdown]).to include("## Features & Enhancements")
  end
end
