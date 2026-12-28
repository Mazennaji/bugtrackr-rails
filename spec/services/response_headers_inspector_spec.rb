require "rails_helper"

RSpec.describe ResponseHeadersInspector do
  it "inspects default response headers and filter parameters" do
    result = described_class.new.call
    expect(result[:default_headers]).to be_a(Hash)
    expect(result[:filter_parameters]).to include("passw")
  end
end
