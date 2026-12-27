require "rails_helper"

RSpec.describe DueDateAdherenceAuditor do
  let(:owner) { User.create!(name: "DA Lead", email: "da-lead@example.com", password: "password123") }
  let(:team) { Team.create!(name: "DA Team", owner: owner) }
  let(:project) { team.projects.create!(name: "DA App") }
  let!(:done_col) { project.columns.create!(name: "Done", position: 1) }

  it "calculates on-time vs late completed issues" do
    done_col.issues.create!(title: "On time", due_date: 2.days.from_now, updated_at: Time.current)
    done_col.issues.create!(title: "Late", due_date: 5.days.ago, updated_at: Time.current)

    report = described_class.new(project: project).call
    expect(report[:total_evaluated]).to eq(2)
    expect(report[:adherence_pct]).to eq(50.0)
  end
end
