require "rails_helper"

RSpec.describe SchemaDdlExporter do
  it "exports SQL CREATE TABLE DDL statements for database tables" do
    result = described_class.new.call
    expect(result[:table_count]).to be > 5
    expect(result[:ddl]).to include("CREATE TABLE issues")
  end
end
