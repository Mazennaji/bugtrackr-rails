require "rails_helper"

RSpec.describe TemplateAdoptionAuditor do
  let(:owner) { User.create!(name: "Tpl Lead", email: "tpl-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Tpl Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Tpl App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "measures issue template adoption and unused templates" do
    project.issue_templates.create!(name: "Bug Report", title_prefix: "[BUG]")
    project.issue_templates.create!(name: "Unused Tpl", title_prefix: "[RFC]")
    todo_col.issues.create!(title: "[BUG] Crash on save")
    todo_col.issues.create!(title: "Ad-hoc task")

    report = described_class.new(project: project).call
    expect(report[:adoption_pct]).to eq(50.0)
    expect(report[:unused_templates].map(&:name)).to eq([ "Unused Tpl" ])
  end
end
