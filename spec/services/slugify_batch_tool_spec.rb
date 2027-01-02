require "rails_helper"

RSpec.describe SlugifyBatchTool do
  it "converts multi-line strings into kebab-case slugs" do
    res = described_class.new(lines_text: "Fix Login Bug!\nAPI v1 Metrics\n\n").call
    expect(res[:count]).to eq(2)
    expect(res[:items]).to eq([
      { source: "Fix Login Bug!", slug: "fix-login-bug" },
      { source: "API v1 Metrics", slug: "api-v1-metrics" }
    ])
  end
end
