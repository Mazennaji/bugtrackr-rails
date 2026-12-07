require "rails_helper"

RSpec.describe Team, type: :model do
  let(:owner) { User.create!(name: "Owner", email: "owner@example.com", password: "password123") }

  it "generates a URL-safe slug from the name on create" do
    team = described_class.create!(name: "Core Platform Team!", owner: owner)
    expect(team.slug).to eq("core-platform-team")
  end

  it "requires a name and unique slug" do
    described_class.create!(name: "Alpha", owner: owner)
    duplicate = described_class.new(name: "Alpha", owner: owner)
    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:slug]).to include("has already been taken")
  end
end
