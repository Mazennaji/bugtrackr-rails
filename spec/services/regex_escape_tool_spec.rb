require "rails_helper"

RSpec.describe RegexEscapeTool do
  it "escapes special regex characters into literal and anchored forms" do
    result = described_class.new(input: "v1.2+hotfix?").call
    expect(result[:escaped]).to eq('v1\.2\+hotfix\?')
    expect(result[:anchored]).to eq('\Av1\.2\+hotfix\?\z')
  end
end
