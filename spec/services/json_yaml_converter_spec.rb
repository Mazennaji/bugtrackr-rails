require "rails_helper"

RSpec.describe JsonYamlConverter do
  it "converts valid JSON into YAML and rejects invalid JSON" do
    ok = described_class.new(json_text: '{"app":"BugTrackr","port":3000}').call
    expect(ok[:valid]).to be(true)
    expect(ok[:yaml]).to include("app: BugTrackr")

    bad = described_class.new(json_text: "{broken").call
    expect(bad[:valid]).to be(false)
  end
end
