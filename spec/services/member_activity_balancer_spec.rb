require "rails_helper"

RSpec.describe MemberActivityBalancer do
  let(:owner) { User.create!(name: "MA Lead", email: "ma-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "MA Team", owner: owner) }
  let(:project) { team.projects.create!(name: "MA App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  before { team.team_members.create!(user: owner, role: "owner") }

  it "counts recent activity events per team member" do
    issue = todo_col.issues.create!(title: "Active issue")
    issue.record_activity!(user: owner, action: "created")

    report = described_class.new(project: project, team: team).call
    expect(report[:rows].first[:event_count]).to eq(1)
  end
end
