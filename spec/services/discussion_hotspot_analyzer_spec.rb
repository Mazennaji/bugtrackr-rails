require "rails_helper"

RSpec.describe DiscussionHotspotAnalyzer do
  let(:owner) { User.create!(name: "Hot Lead", email: "hot-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Hot Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Hot App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "ranks open issues exceeding the minimum comment threshold" do
    hot = todo_col.issues.create!(title: "API pagination debate")
    3.times { |i| hot.comments.create!(user: owner, body: "Point #{i}") }
    todo_col.issues.create!(title: "Quiet issue")

    report = described_class.new(project: project, min_comments: 3).call
    expect(report[:hotspot_count]).to eq(1)
    expect(report[:hotspots].first[:comment_count]).to eq(3)
  end
end
