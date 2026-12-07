require "rails_helper"

RSpec.describe Activity, type: :model do
  let(:user) { User.create!(name: "Alice", email: "act_alice@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Act Team", owner: user) }
  let(:project) { Project.create!(name: "Tracker", team: team) }
  let(:column) { Column.create!(name: "Todo", position: 1, project: project) }
  let(:issue) { Issue.create!(title: "Audit me", column: column) }

  it "is valid with a supported action" do
    activity = described_class.new(issue: issue, user: user, action: "moved", metadata: { from: "Todo", to: "Done" })
    expect(activity).to be_valid
  end

  it "rejects unknown actions" do
    activity = described_class.new(issue: issue, user: user, action: "hacked")
    expect(activity).not_to be_valid
  end
end
