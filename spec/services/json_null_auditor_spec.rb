require "rails_helper"

RSpec.describe JsonNullAuditor do
  it "counts total values, nulls, and empty strings in JSON" do
    result = described_class.new(raw_json: '{"a":null,"b":"","c":42}').call
    expect(result[:valid]).to be(true)
    expect(result[:total_values]).to eq(3)
    expect(result[:null_count]).to eq(1)
    expect(result[:empty_string_count]).to eq(1)
  end
end
