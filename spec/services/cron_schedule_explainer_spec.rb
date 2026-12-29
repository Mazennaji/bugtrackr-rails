require "rails_helper"

RSpec.describe CronScheduleExplainer do
  it "parses valid 5-field cron expressions and flags invalid ones" do
    ok = described_class.new(expression: "*/15 * * * *").call
    expect(ok[:valid]).to be(true)
    expect(ok[:parts].size).to eq(5)

    bad = described_class.new(expression: "* *").call
    expect(bad[:valid]).to be(false)
  end
end
