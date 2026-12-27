require "rails_helper"

RSpec.describe LabelTaxonomyAuditor do
  let(:owner) { User.create!(name: "Lbl Lead", email: "lbl-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Lbl Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Lbl App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "detects unused labels, near-duplicates, and unlabeled high-priority issues" do
    project.labels.create!(name: "Bug Fix", color: "#ef4444")
    project.labels.create!(name: "bug-fix", color: "#f97316")
    todo_col.issues.create!(title: "Urgent DB lock", priority: "critical")

    report = described_class.new(project: project).call

    expect(report[:unused_count]).to eq(2)
    expect(report[:duplicate_groups_count]).to eq(1)
    expect(report[:unlabeled_high_count]).to eq(1)
  end
end
