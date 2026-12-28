require "rails_helper"

RSpec.describe RouteCatalogExplorer do
  it "lists and filters application routes by query and HTTP verb" do
    result = described_class.new(query: "health", verb: "GET").call
    expect(result[:count]).to be >= 1
    expect(result[:routes].map { |r| r[:path] }).to include("/api/v1/health")
  end
end
