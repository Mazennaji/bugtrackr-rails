require "rails_helper"

RSpec.describe YamlJsonConverter do
  it "converts valid YAML to formatted JSON and rejects syntax errors" do
    ok = described_class.new(yaml_text: "app: BugTrackr\nversion: 1").call
    expect(ok[:valid]).to be(true)
    expect(ok[:json]).to include('"app": "BugTrackr"')

    bad = described_class.new(yaml_text: "a: [1, 2").call
    expect(bad[:valid]).to be(false)
  end
end
