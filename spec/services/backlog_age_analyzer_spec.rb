require "rails_helper"

RSpec.describe BacklogAgeAnalyzer do
  let(:owner) { User.create!(name: "BA2 Lead", email: "ba2-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "BA2 Team", owner: owner) }
  let(:project) { team.projects.create!(name: "BA2 App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "calculates average and max age of unscheduled backlog issues" do
    issue = todo_col.issues.create!(title: "Old backlog item")
    issue.update_columns(created_at: 10.days.ago)

    result = described_class.new(project: project).call
    expect(result[:count]).to eq(1)
    expect(result[:max_age_days]).to be >= 9.9
  end
end
