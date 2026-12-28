class SchemaHealthInspector
  def call
    conn = ActiveRecord::Base.connection
    tables = conn.tables.sort.map do |tbl|
      count = conn.select_value("SELECT COUNT(*) FROM #{conn.quote_table_name(tbl)}").to_i
      indexes = conn.indexes(tbl).size
      { name: tbl, rows: count, indexes: indexes }
    end
    {
      adapter: conn.adapter_name,
      tables: tables,
      total_tables: tables.size,
      total_rows: tables.sum { |t| t[:rows] },
      total_indexes: tables.sum { |t| t[:indexes] }
    }
  end
end
