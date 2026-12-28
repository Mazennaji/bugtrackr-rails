require "rails_helper"

RSpec.describe WebhookPayloadSimulator do
  let(:owner) { User.create!(name: "WS Lead", email: "ws-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "WS Team", owner: owner) }
  let(:project) { team.projects.create!(name: "WS App") }

  it "simulates a signed webhook event payload" do
    hook = project.webhooks.create!(url: "https://hooks.example.com/sim", events: [ "issue.created" ])
    result = described_class.new(webhook: hook, event: "issue.created").call
    expect(result[:signature]).to start_with("sha256=")
    expect(result[:payload]).to include("issue.created")
  end
end
