require "rails_helper"

RSpec.describe ZeroWorklogScanner do
  let(:owner) { User.create!(name: "ZW Lead", email: "zw-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "ZW Team", owner: owner) }
  let(:project) { team.projects.create!(name: "ZW App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "finds assigned open issues with no worklogs" do
    issue = todo_col.issues.create!(title: "No time logged", assignee: owner)

    result = described_class.new(project: project).call
    expect(result[:count]).to eq(1)
    expect(result[:issues]).to include(issue)
  end
end
