require "rails_helper"

RSpec.describe DeliveryForecaster do
  let(:owner) { User.create!(name: "Ada", email: "ada-forecast@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Forecast Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Forecast App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }

  it "computes optimistic, expected, and conservative scenarios plus SVG trend coordinates" do
    3.times { |n| todo_col.issues.create!(title: "Open task #{n}", priority: "medium") }
    2.times { |n| done_col.issues.create!(title: "Shipped task #{n}", priority: "high") }

    report = described_class.new(project: project, override_velocity: 4.0, extra_scope: 5, weeks_window: 8).call

    expect(report[:open_count]).to eq(3)
    expect(report[:done_count]).to eq(2)
    expect(report[:simulated_remaining]).to eq(8)
    expect(report[:scenarios].size).to eq(4)
    expect(report[:scenarios].first[:weeks_needed]).to eq(2.0)
    expect(report[:chart][:dots].size).to eq(8)
  end
end
