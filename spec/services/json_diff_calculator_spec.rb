require "rails_helper"

RSpec.describe JsonDiffCalculator do
  it "detects added, removed, and changed JSON keys" do
    result = described_class.new(left_json: '{"a":1,"b":2}', right_json: '{"a":10,"c":3}').call
    expect(result[:valid]).to be(true)
    expect(result[:change_count]).to eq(3)
    statuses = result[:changes].index_by { |c| c[:key] }.transform_values { |c| c[:status] }
    expect(statuses).to eq("a" => "changed", "b" => "removed", "c" => "added")
  end
end
