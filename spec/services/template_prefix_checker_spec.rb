require "rails_helper"

RSpec.describe TemplatePrefixChecker do
  let(:owner) { User.create!(name: "TP Lead", email: "tp-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "TP Team", owner: owner) }
  let(:project) { team.projects.create!(name: "TP App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "counts bracketed title prefixes and checks template formalization" do
    project.issue_templates.create!(name: "Bug", title_prefix: "[BUG]")
    todo_col.issues.create!(title: "[BUG] Login error")
    todo_col.issues.create!(title: "[OPS] Rotate key")

    report = described_class.new(project: project).call
    expect(report[:prefix_count]).to eq(2)
    bug_row = report[:rows].find { |r| r[:prefix] == "[BUG]" }
    expect(bug_row[:formalized]).to be(true)
  end
end
