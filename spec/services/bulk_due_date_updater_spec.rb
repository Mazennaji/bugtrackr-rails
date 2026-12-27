require "rails_helper"

RSpec.describe BulkDueDateUpdater do
  let(:owner) { User.create!(name: "BD Lead", email: "bd-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BD Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BD App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "sets a due date on selected undated open issues" do
    issue = todo_col.issues.create!(title: "Needs deadline")
    updater = described_class.new(project: project)
    expect(updater.call[:undated_count]).to eq(1)

    target = 5.days.from_now.to_date
    count = updater.apply!(issue_ids: [ issue.id ], due_date: target, actor: owner)
    expect(count).to eq(1)
    expect(issue.reload.due_date.to_date).to eq(target)
  end
end
