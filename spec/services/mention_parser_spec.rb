require "rails_helper"

RSpec.describe MentionParser do
  let!(:alice) { User.create!(name: "Alice Smith", email: "alice@example.com", password: "password123") }
  let!(:bob) { User.create!(name: "Bob Jones", email: "bob.j@example.com", password: "password123") }
  let!(:outsider) { User.create!(name: "Outsider", email: "outsider@example.com", password: "password123") }
  let!(:team) { Team.create!(name: "Mention Team", owner: alice) }

  before do
    TeamMember.create!(team: team, user: alice, role: "owner")
    TeamMember.create!(team: team, user: bob, role: "developer")
  end

  it "matches team members by email or local handle and ignores outsiders and author" do
    users = described_class.extract_users(
      "Hey @bob.j and @alice@example.com and @outsider, please check!",
      team: team,
      exclude_user: alice
    )

    expect(users).to eq([ bob ])
  end
end
