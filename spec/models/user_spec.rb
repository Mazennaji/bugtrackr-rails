require "rails_helper"

RSpec.describe User, type: :model do
  describe "validations" do
    it "is valid with name, email, and password" do
      user = described_class.new(name: "Alice", email: "alice@example.com", password: "password123")
      expect(user).to be_valid
    end

    it "requires name and email" do
      user = described_class.new(password: "password123")
      expect(user).not_to be_valid
      expect(user.errors[:name]).to include("can't be blank")
      expect(user.errors[:email]).to include("can't be blank")
    end

    it "enforces case-insensitive unique email and downcases before save" do
      described_class.create!(name: "Alice", email: "Alice@Example.com", password: "password123")
      expect(described_class.last.email).to eq("alice@example.com")

      duplicate = described_class.new(name: "Bob", email: "ALICE@example.com", password: "password123")
      expect(duplicate).not_to be_valid
    end

    it "requires password minimum length of 6" do
      user = described_class.new(name: "Alice", email: "short@example.com", password: "123")
      expect(user).not_to be_valid
    end
  end

  describe "scopes" do
    it "filters active and admin users" do
      active_admin = described_class.create!(name: "Admin", email: "admin@example.com", password: "password123", admin: true)
      banned_user = described_class.create!(name: "Banned", email: "banned@example.com", password: "password123", banned: true)

      expect(described_class.active).to include(active_admin)
      expect(described_class.active).not_to include(banned_user)
      expect(described_class.admins).to include(active_admin)
      expect(described_class.admins).not_to include(banned_user)
    end
  end
end
