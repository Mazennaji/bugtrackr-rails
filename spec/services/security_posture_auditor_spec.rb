require "rails_helper"

RSpec.describe SecurityPostureAuditor do
  it "evaluates security posture checks and returns a score" do
    result = described_class.new.call
    expect(result[:checks].size).to eq(4)
    expect(result[:score]).to be_between(0, 100)
  end
end
