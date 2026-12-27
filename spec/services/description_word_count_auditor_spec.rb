require "rails_helper"

RSpec.describe DescriptionWordCountAuditor do
  let(:owner) { User.create!(name: "WC2 Lead", email: "wc2-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "WC2 Team", owner: owner) }
  let(:project) { team.projects.create!(name: "WC2 App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "computes average word count and empty description count" do
    todo_col.issues.create!(title: "Four words", description: "One two three four")
    todo_col.issues.create!(title: "Empty", description: "")

    report = described_class.new(project: project).call
    expect(report[:avg_words]).to eq(2.0)
    expect(report[:empty_count]).to eq(1)
  end
end
