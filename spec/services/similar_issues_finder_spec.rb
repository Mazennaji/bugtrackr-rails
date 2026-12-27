require "rails_helper"

RSpec.describe SimilarIssuesFinder do
  let(:owner) { User.create!(name: "SI Lead", email: "si-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "SI Team", owner: owner) }
  let(:project) { team.projects.create!(name: "SI App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "ranks issues sharing labels and title keywords higher" do
    label = project.labels.create!(name: "Auth", color: "#ef4444")
    target = todo_col.issues.create!(title: "Fix login token expiry")
    target.labels << label

    match = todo_col.issues.create!(title: "Refresh login token")
    match.labels << label
    unrelated = todo_col.issues.create!(title: "Update footer copyright")

    results = described_class.new(issue: target).call
    expect(results.map { |r| r[:issue] }).to include(match)
    expect(results.map { |r| r[:issue] }).not_to include(unrelated)
  end
end
