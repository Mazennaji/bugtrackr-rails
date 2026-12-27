require "rails_helper"

RSpec.describe RecurringTemplateRunner do
  let(:owner) { User.create!(name: "Ritual Lead", email: "recurring-tpl@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Ritual Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Ritual App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:template) do
    project.issue_templates.create!(
      name: "Weekly Release Audit",
      title_prefix: "[OPS]",
      description_template: "Verify backups and error budgets.",
      default_priority: "high"
    )
  end

  it "spawns recurring cadence issues from a project template with activity metadata" do
    runner = described_class.new(project: project)
    created = runner.spawn_from_template!(
      template: template,
      column: todo_col,
      actor: owner,
      cadence: "Weekly",
      count: 2
    )

    expect(created.size).to eq(2)
    expect(created.first.title).to include("[OPS] Weekly Release Audit")
    expect(created.first.priority).to eq("high")
    expect(runner.call[:recent_runs].size).to eq(2)
  end
end
