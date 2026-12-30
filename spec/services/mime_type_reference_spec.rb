require "rails_helper"

RSpec.describe MimeTypeReference do
  it "filters MIME types by extension or MIME string" do
    result = described_class.new(query: "svg").call
    expect(result[:count]).to eq(1)
    expect(result[:types].first[:mime]).to eq("image/svg+xml")
  end
end
