require "rails_helper"

RSpec.describe Issue, type: :model do
  let(:owner) { User.create!(name: "Owner", email: "issue_owner@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Issue Team", owner: owner) }
  let(:project) { Project.create!(name: "Tracker", team: team) }
  let(:column) { Column.create!(name: "Backlog", position: 1, project: project) }

  it "is valid with a title and valid priority" do
    issue = described_class.new(title: "Fix crash", priority: "high", column: column)
    expect(issue).to be_valid
  end

  it "rejects invalid priorities" do
    issue = described_class.new(title: "Fix crash", priority: "urgent", column: column)
    expect(issue).not_to be_valid
    expect(issue.errors[:priority]).to include("is not included in the list")
  end

  it "validates attachment content types" do
    issue = described_class.create!(title: "Upload test", column: column)
    issue.attachments.attach(
      io: StringIO.new("binary"),
      filename: "malware.exe",
      content_type: "application/x-msdownload"
    )
    expect(issue).not_to be_valid
    expect(issue.errors[:attachments].join).to include("unsupported content type")
  end
end
