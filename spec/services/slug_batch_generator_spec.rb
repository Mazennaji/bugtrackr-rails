require "rails_helper"

RSpec.describe SlugBatchGenerator do
  it "generates unique collision-free slugs from multi-line titles" do
    result = described_class.new(lines_text: "Auth Bug\nAuth Bug\nAPI Docs").call
    expect(result[:slugs]).to eq(%w[auth-bug auth-bug-2 api-docs])
  end
end
