require "rails_helper"

RSpec.describe IssueQueryParser do
  let(:user) { User.create!(name: "Yukihiro", email: "matz-query@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Query Team", owner: user) }
  let(:project) { team.projects.create!(name: "Query App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let!(:docs_label) { project.labels.create!(name: "Docs", color: "#64748b") }

  it "parses predicates, negations, quoted phrases, and sort directives" do
    hit = todo_col.issues.create!(title: "Fix webhook retry timeout", priority: "critical", assignee: user)
    excluded_label = todo_col.issues.create!(title: "Update webhook retry guide", priority: "high", assignee: user)
    excluded_label.labels << docs_label
    done_col.issues.create!(title: "Old webhook retry bug", priority: "critical", assignee: user)

    result = described_class.new(
      project: project,
      current_user: user,
      query_string: 'is:open priority:critical,high assignee:me -label:docs "webhook retry" sort:priority'
    ).call

    expect(result[:issues]).to eq([ hit ])
    expect(result[:tokens].size).to eq(6)
  end
end
