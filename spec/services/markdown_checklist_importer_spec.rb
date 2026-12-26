require "rails_helper"

RSpec.describe MarkdownChecklistImporter do
  let(:owner) { User.create!(name: "Spec Author", email: "md-import@example.com", password: "password123") }
  let(:team) { Team.create!(name: "MD Team", owner: owner) }
  let(:project) { team.projects.create!(name: "MD App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let!(:sec_label) { project.labels.create!(name: "Security", color: "#a855f7") }

  it "parses headings, priority tags, labels, and nested subtasks into persisted issues" do
    md = <<~MARKDOWN
      ## Hardening Plan
      - [ ] Rotate signing keys [critical] #Security
        - [ ] Generate new keypair
        - [x] Document rotation steps
      - [x] Archive legacy logs [low]
    MARKDOWN

    importer = described_class.new(project: project, markdown_text: md)
    created = importer.import!(column: todo_col, actor: owner)

    expect(created.size).to eq(2)
    first = created.first
    expect(first.title).to eq("Rotate signing keys")
    expect(first.priority).to eq("critical")
    expect(first.labels).to include(sec_label)
    expect(first.subtasks.count).to eq(2)
    expect(created.last.column).to eq(done_col)
  end
end
