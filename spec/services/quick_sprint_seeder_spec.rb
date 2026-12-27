require "rails_helper"

RSpec.describe QuickSprintSeeder do
  let(:owner) { User.create!(name: "Seed Lead", email: "seed-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Seed Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Seed App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "creates a planned sprint and seeds top unscheduled issues" do
    3.times { |i| todo_col.issues.create!(title: "Backlog #{i}", priority: "high") }

    seeder = described_class.new(project: project)
    result = seeder.create_and_seed!(name: "Sprint Seed", pull_limit: 2, actor: owner)

    expect(result[:sprint]).to be_persisted
    expect(result[:pulled_count]).to eq(2)
    expect(result[:sprint].issues.count).to eq(2)
  end
end
