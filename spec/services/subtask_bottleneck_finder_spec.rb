require "rails_helper"

RSpec.describe SubtaskBottleneckFinder do
  let(:owner) { User.create!(name: "SB2 Lead", email: "sb2-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SB2 Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SB2 App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "finds open issues with >=3 unchecked subtasks" do
    issue = todo_col.issues.create!(title: "Big checklist")
    3.times { |i| issue.subtasks.create!(title: "Step #{i}", completed: false, position: i + 1) }

    report = described_class.new(project: project, min_unchecked: 3).call
    expect(report[:bottleneck_count]).to eq(1)
  end
end
