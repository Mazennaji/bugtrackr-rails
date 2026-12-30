class ColumnDefaultsInspector
  def initialize(table: "issues")
    @table = table.to_s.strip
  end

  def call
    conn = ActiveRecord::Base.connection
    tables = conn.tables.sort
    selected = tables.include?(@table) ? @table : (tables.include?("issues") ? "issues" : tables.first)

    cols = conn.columns(selected).map do |col|
      { name: col.name, sql_type: col.sql_type, null: col.null, default: col.default }
    end

    { table: selected, tables: tables, columns: cols }
  end
end
