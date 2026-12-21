require "rails_helper"

RSpec.describe AtomFeedBuilder do
  let(:owner) { User.create!(name: "Atom Author", email: "atom-feed@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Feed Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Feed & <XML> App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "generates XML-escaped RFC-4287 Atom 1.0 syndication entries" do
    issue = todo_col.issues.create!(title: "Handle <script> & quotes safely", priority: "high", assignee: owner)
    issue.comments.create!(user: owner, body: "Verified & approved")

    feed = described_class.new(project: project, base_url: "http://127.0.0.1:3000", kind: "all").call

    expect(feed[:entries].size).to be >= 2
    expect(feed[:xml]).to include('<feed xmlns="http://www.w3.org/2005/Atom">')
    expect(feed[:xml]).to include("Feed &amp; &lt;XML&gt; App")
    expect(feed[:xml]).to include("Handle &lt;script&gt; &amp; quotes safely")
  end
end
