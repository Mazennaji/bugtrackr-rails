require "rails_helper"

RSpec.describe CommentResponseAuditor do
  let(:owner) { User.create!(name: "Resp Lead", email: "resp-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Resp Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Resp App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "flags open issues waiting on a response beyond SLA hours" do
    issue = todo_col.issues.create!(title: "Waiting question")
    issue.comments.create!(user: owner, body: "Any update?", created_at: 30.hours.ago)

    report = described_class.new(project: project, sla_hours: 24).call
    expect(report[:waiting_count]).to eq(1)
  end
end
