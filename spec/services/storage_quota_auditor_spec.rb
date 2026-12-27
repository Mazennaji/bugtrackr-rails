require "rails_helper"

RSpec.describe StorageQuotaAuditor do
  let(:owner) { User.create!(name: "Sto Lead", email: "sto-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Sto Team", owner: owner) }
  let(:project) { team.projects.create!(name: "Sto App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }

  it "returns zero usage when no attachments exist" do
    todo_col.issues.create!(title: "No files")
    report = described_class.new(project: project).call
    expect(report[:file_count]).to eq(0)
    expect(report[:total_bytes]).to eq(0)
  end
end
