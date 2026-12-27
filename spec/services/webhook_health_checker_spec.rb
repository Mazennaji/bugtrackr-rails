require "rails_helper"

RSpec.describe WebhookHealthChecker do
  let(:owner) { User.create!(name: "WH Lead", email: "wh-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "WH Team", owner: owner) }
  let(:project) { team.projects.create!(name: "WH App") }

  it "audits webhooks for HTTPS, active status, and signing secret" do
    project.webhooks.create!(url: "https://hooks.example.com/ok", secret: "sec123", active: true)
    project.webhooks.create!(url: "http://insecure.example.com/bad", active: false)

    report = described_class.new(project: project).call
    expect(report[:total_hooks]).to eq(2)
    expect(report[:healthy_count]).to eq(1)
  end
end
