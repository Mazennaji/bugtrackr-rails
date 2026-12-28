require "rails_helper"

RSpec.describe EnvChecklistAuditor do
  it "audits core runtime environment checks" do
    result = described_class.new.call
    expect(result[:checks]).to be_an(Array)
    expect(result[:total]).to eq(4)
    expect(result[:passed]).to be >= 3
  end
end
