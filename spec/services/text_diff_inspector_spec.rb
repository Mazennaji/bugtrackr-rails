require "rails_helper"

RSpec.describe TextDiffInspector do
  it "identifies added, removed, and unchanged lines" do
    result = described_class.new(left: "a\nb", right: "b\nc").call
    expect(result[:removed_count]).to eq(1)
    expect(result[:added_count]).to eq(1)
    expect(result[:unchanged_count]).to eq(1)
  end
end
