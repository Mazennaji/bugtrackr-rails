require "rails_helper"

RSpec.describe Team, type: :model do
  let(:owner) { User.create!(name: "Owner", email: "owner@example.com", password: "password123") }

  it "generates a URL-safe slug from the name on create" do
    team = described_class.create!(name: "Core Platform Team!", owner: owner)
    expect(team.slug).to eq("core-platform-team")
  end

  it "auto-deduplicates slugs when two teams share the same name" do
    first = described_class.create!(name: "Alpha", owner: owner)
    second = described_class.create!(name: "Alpha", owner: owner)
    expect(first.slug).to eq("alpha")
    expect(second.slug).to eq("alpha-2")
  end

  it "rejects an explicit duplicate slug" do
    described_class.create!(name: "Beta", owner: owner)
    duplicate = described_class.new(name: "Gamma", slug: "beta", owner: owner)
    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:slug]).to include("has already been taken")
  end
end
