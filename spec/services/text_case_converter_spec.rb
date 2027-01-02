require "rails_helper"

RSpec.describe TextCaseConverter do
  it "converts text into snake, kebab, pascal, and camel case" do
    res = described_class.new(text: "BugTrackr API Tool").call
    expect(res[:snake_case]).to eq("bug_trackr_api_tool")
    expect(res[:kebab_case]).to eq("bug-trackr-api-tool")
    expect(res[:pascal_case]).to eq("BugTrackrApiTool")
    expect(res[:camel_case]).to eq("bugTrackrApiTool")
  end
end
