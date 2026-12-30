require "rails_helper"

RSpec.describe ColumnDefaultsInspector do
  it "inspects column types, nullability, and defaults for a table" do
    result = described_class.new(table: "issues").call
    expect(result[:table]).to eq("issues")
    expect(result[:columns].any? { |c| c[:name] == "title" }).to be(true)
  end
end
