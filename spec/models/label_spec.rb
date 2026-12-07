require "rails_helper"

RSpec.describe Label, type: :model do
  let(:owner) { User.create!(name: "Owner", email: "label_owner@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Label Team", owner: owner) }
  let(:project) { Project.create!(name: "Tracker", team: team) }

  it "is valid with a unique name and valid hex color" do
    label = described_class.new(name: "bug", color: "#ef4444", project: project)
    expect(label).to be_valid
  end

  it "rejects invalid hex color codes" do
    label = described_class.new(name: "bug", color: "red", project: project)
    expect(label).not_to be_valid
    expect(label.errors[:color].join).to include("valid hex color")
  end

  it "enforces case-insensitive uniqueness per project" do
    described_class.create!(name: "Backend", color: "#3b82f6", project: project)
    duplicate = described_class.new(name: "backend", color: "#10b981", project: project)
    expect(duplicate).not_to be_valid
  end
end
